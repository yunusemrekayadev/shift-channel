# Shift Channel

A shift-handover messenger for teams that work through intermittent connectivity. Operators can read cached channels, queue updates offline, and receive messages they missed when they reconnect.

[![Shift Channel CI](https://github.com/yunusemrekayadev/shift-channel/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/yunusemrekayadev/shift-channel/actions/workflows/ci.yml)

## Screenshots

### Light theme

| Channels | Operations timeline | Maintenance timeline |
| --- | --- | --- |
| <img src="docs/screenshots/channels.png" width="200" alt="Channel list with the night-shift hero, a queued message pill, and color-coded channel cards"> | <img src="docs/screenshots/timeline.png" width="200" alt="Operations messages with author initials, timestamps, and a delivered message"> | <img src="docs/screenshots/maintenance.png" width="200" alt="Maintenance messages with a queued message while offline"> |

| Settings |
| --- |
| <img src="docs/screenshots/settings.png" width="200" alt="Settings with preference and demo workspace cards"> |

### Dark theme

| Channels | Operations timeline | Maintenance timeline |
| --- | --- | --- |
| <img src="docs/screenshots/channels-dark.png" width="200" alt="Channel list with the night-shift hero, a queued message pill, and color-coded channel cards in the dark theme"> | <img src="docs/screenshots/timeline-dark.png" width="200" alt="Operations messages with author initials, timestamps, and a delivered message in the dark theme"> | <img src="docs/screenshots/maintenance-dark.png" width="200" alt="Maintenance messages with a queued message while offline in the dark theme"> |

| Settings |
| --- |
| <img src="docs/screenshots/settings-dark.png" width="200" alt="Settings with preference and demo workspace cards in the dark theme"> |

### Turkish

| Kanallar | Operasyon | Bakım (koyu) | Ayarlar (koyu) |
| --- | --- | --- | --- |
| <img src="docs/screenshots/channels-tr.png" width="200" alt="Turkish channel list"> | <img src="docs/screenshots/timeline-tr.png" width="200" alt="Turkish operations timeline"> | <img src="docs/screenshots/maintenance-tr-dark.png" width="200" alt="Turkish maintenance timeline in the dark theme"> | <img src="docs/screenshots/settings-tr-dark.png" width="200" alt="Turkish settings in the dark theme"> |

Every screen is also captured as `*-tr.png` and `*-tr-dark.png` in [`docs/screenshots`](docs/screenshots).

## Features

- Operations, Maintenance, and Dispatch channels with cached message history.
- Persistent offline outbox with queued, delivered, and attention-needed states.
- WebSocket notifications, cursor-based recovery, and periodic HTTP reconciliation.
- English and Turkish, light/dark/system appearance, and a wider two-panel layout.
- A demo workspace with sample messages, a simulated outage, and simulated incoming updates.

## Design and theming

The interface uses Material 3 with a night-shift navy palette and a signal amber accent. All tokens live in [`lib/core/theme.dart`](lib/core/theme.dart).

- `buildShiftTheme(Brightness)` derives the color scheme from a navy seed (`#27507A`) with tuned cool surfaces and styles cards, filled inputs, buttons, switches, the navigation bar and rail, dialogs, and snack bars in one place.
- The `ShiftPalette` theme extension holds the hero gradient, the amber accent, a color for each channel (operations, maintenance, dispatch), and the live, queued, and needs-attention delivery colors. Each token has a light and a dark value, and widgets read them through `context.shift`.
- Message bubbles use asymmetric corners, author initials for teammates, and a delivery icon on your own messages. The connection badge in the app bar turns green when the channel is live.
- The app follows the system light or dark mode by default, and Settings can force either one. Every screen is designed for both English and Turkish.

## Architecture

```mermaid
flowchart LR
  UI["Flutter pages"] --> B["ChannelCubit"]
  B --> L["Drift adapter"]
  B --> N["HTTP and WebSocket adapter"]
  L --> SQ["SQLite and encrypted payloads"]
  L --> K["OS secure storage"]
  N --> G["Node.js gateway"]
  G --> C["ScyllaDB CQL"]
```

| Technology | Decision |
| --- | --- |
| Flutter and Material 3 | Share a responsive UI across Android and iOS with ARB localization and explicit accessibility labels. |
| Bloc, GetIt, go_router | Cubit manages connectivity, queue state, and WebSocket reconnection. GetIt injects domain adapters, and go_router manages channels and settings. |
| Drift + AES-256-GCM | Write drafts to SQLite before contacting the gateway. Apply message pages and save their checkpoints in one transaction. Bind encrypted author and message text to the channel and message ID. |
| ScyllaDB | Partition the timeline by channel and UTC day. Use a conditional batch to advance the sequence and append a feed row and receipt together. |
| WebSocket + HTTP | Push channel invalidations over WebSocket and fetch authorized message pages over HTTP. Periodic HTTP reconciliation covers interrupted connections or updates handled by another gateway instance. |

### Message delivery

1. Assign the message an ID with a UTC creation day and random suffix. Save it to Drift before the first send.
2. The gateway authenticates the operator, checks the ID and body, and uses one partition-local ScyllaDB batch to advance the head and insert both message rows.
3. A repeated send for the same operator and payload returns the existing sequence. A mismatched replay returns a conflict.
4. The app retrieves rows after each saved day cursor. Drift verifies contiguous sequences before committing both the rows and their new cursors.
5. The gateway accepts messages from the current UTC day and the six preceding UTC days. The app keeps cached history on the device. An expired submission is shown as requiring attention and can be copied or discarded.

[ScyllaDB data modeling](https://docs.scylladb.com/manual/stable/cql/ddl.html) · [ScyllaDB lightweight transactions](https://docs.scylladb.com/manual/stable/features/lwt.html) · [Native Drift](https://drift.simonbinder.eu/platforms/vm/)

## Data model

```mermaid
erDiagram
  SCYLLA_TIMELINE {
    string channel PK
    string bucket PK
    string position PK
    int head "partition static column"
    int sequence
    string message_id
    string author
    string body
    timestamp accepted_at
  }
  DRIFT_MESSAGES {
    string channel PK
    string id PK
    string bucket
    date timestamp
    int sequence "null for outbox"
    string payload "AES-256-GCM ciphertext"
    string issue
  }
  DRIFT_CHECKPOINTS {
    string channel PK
    string bucket PK
    int sequence
  }
  SCYLLA_TIMELINE ||--o{ DRIFT_MESSAGES : synchronizes
  DRIFT_CHECKPOINTS ||--o{ DRIFT_MESSAGES : tracks
```

`position` uses `m:<zero-padded-sequence>` for feed rows and `i:<message-id>` for receipt rows. Both live in the same CQL partition. The schema retains rows for 30 days. The gateway serves a seven-day window. Drift stores the body and author as ciphertext and keeps the channel, dates, message IDs, and delivery metadata queryable.

## Project structure

```text
shift-channel/
├── .github/workflows/ci.yml
├── android/
├── ios/
├── backend/
│   ├── channel.test.mjs
│   ├── compose.yml
│   ├── configure.mjs
│   ├── protocol.mjs
│   ├── schema.cql
│   ├── scylla.mjs
│   └── server.mjs
├── integration_test/
├── lib/
│   ├── core/
│   ├── features/handover/
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   ├── l10n/
│   └── main.dart
├── test/
└── pubspec.yaml
```

## Run the demo

Install Flutter 3.47.7 and start an Android emulator or connect an Android device. An iOS build requires macOS and Xcode.

```sh
flutter pub get --enforce-lockfile
flutter run
```

In **Settings**, turn on **Simulate being offline**. Open Operations and send a message. Back in Settings, select **Simulate an incoming update**, then restore the connection. The message you queued becomes delivered and the simulated incoming message appears in Operations.

## Run the ScyllaDB workspace

Install Node.js 24 and Docker Compose. From the project root, run:

```sh
npm --prefix backend ci
node backend/configure.mjs --prepare
docker compose -p shift-channel -f backend/compose.yml up -d
node --env-file=backend/.env backend/configure.mjs
node --env-file=backend/.env backend/server.mjs
```

The fixture starts one ScyllaDB node and creates the `shift_channel` keyspace with RF 1 and vnode-based partitions. The gateway listens on 8796 and ScyllaDB is mapped to host port 19142. Copy the root `.env.example` to an ignored `.env` file and start Flutter on Android Emulator:

```sh
flutter run --dart-define-from-file=.env
```

The ignored `backend/.env` contains generated local keys for `riley` and `morgan`. Enter one operator's key in **Settings → Team access key**. A device workspace is bound to its operator. To try a second operator, use another emulator or device.

### Deploy the gateway

Create a keyspace with replication appropriate to your cluster and apply `backend/schema.cql` inside it. Restrict the CQL role to reads and writes on the timeline table, use private networking, and set `SHIFT_CQL_HOSTS`, `SHIFT_CQL_PORT`, `SHIFT_CQL_DC`, and `SHIFT_KEYSPACE` for the service. Set `SHIFT_CQL_USER`, `SHIFT_CQL_PASSWORD`, and `SHIFT_CQL_CA` for authenticated TLS connections. Supply `SHIFT_MEMBERS` as comma-separated `name:key` pairs from your secret manager. Operator keys are 32 random bytes encoded as lowercase hex. Configure your HTTPS ingress to support WebSocket upgrades and rate-limit the HTTP routes. Set the Flutter API origin to HTTPS.

The current deployment model uses one team's channel set and pre-provisioned operator keys. Device credentials are stored in the OS vault. The debug app can use loopback HTTP for development.

## Tests and delivery

```sh
dart run build_runner build
flutter analyze --no-pub
flutter test --no-pub --coverage
dart run tool/check_coverage.dart
npm --prefix backend test
flutter test --no-pub integration_test -d emulator-5554
```

For the ScyllaDB tests, start the fixture, set `SHIFT_LIVE_TEST=1`, and run `node --env-file=backend/.env --test backend/channel.test.mjs`. The tests exercise concurrent retry, day-partition pagination, authenticated WebSockets, and recovery after a socket gap.

For live Android integration, start the same gateway and pass an ignored JSON file using `--dart-define-from-file`. Set `SHIFT_BACKEND` to `scylla`, use the API URL for the emulator, and assign the fixture operator keys to `SHIFT_TEST_KEY` and `SHIFT_TEST_PEER_KEY`. The test reopens a real Drift database, submits a persisted update, and receives both a missed and a live message from the second operator.

GitHub Actions verifies the Flutter code, enforces 60% line coverage, builds a debug APK, and runs the Android and ScyllaDB tests. The `main`, `dev`, and `test` branches map to matching GitHub environments for verified previews. Use Conventional Commits, such as `fix: persist channel checkpoints with received messages`.

## Next improvements

Add team-managed identity and access revocation, notification delivery outside the foreground, configurable retention, and throughput benchmarks for busy channel partitions.

## License

[MIT](LICENSE).
