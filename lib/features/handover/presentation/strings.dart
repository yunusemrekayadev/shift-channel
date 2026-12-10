import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/channel.dart';

AppLocalizations labels(BuildContext context) => AppLocalizations.of(context)!;

extension ShiftLabels on AppLocalizations {
  String channelName(WorkChannel channel) => switch (channel) {
    WorkChannel.operations => operations,
    WorkChannel.maintenance => maintenance,
    WorkChannel.dispatch => dispatch,
  };
  String channelDetail(WorkChannel channel) => switch (channel) {
    WorkChannel.operations => operationsDetail,
    WorkChannel.maintenance => maintenanceDetail,
    WorkChannel.dispatch => dispatchDetail,
  };
  String issueMessage(Issue issue) => switch (issue) {
    Issue.invalid => invalid,
    Issue.unavailable => unavailable,
    Issue.unauthorized => unauthorized,
    Issue.expired => expired,
    Issue.conflict => conflict,
    Issue.storage => storage,
    Issue.profile => profile,
  };
  String wireLabel(WireState wire) => switch (wire) {
    WireState.live => online,
    WireState.connecting => connecting,
    WireState.polling => polling,
    WireState.offline => offline,
  };
}

IconData channelIcon(WorkChannel channel) => switch (channel) {
  WorkChannel.operations => Icons.handyman_outlined,
  WorkChannel.maintenance => Icons.build_circle_outlined,
  WorkChannel.dispatch => Icons.local_shipping_outlined,
};

void showMessage(BuildContext context, String value) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(value)));
}
