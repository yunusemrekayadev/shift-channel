import cassandra from 'cassandra-driver';
import { readFile } from 'node:fs/promises';
import { setTimeout } from 'node:timers/promises';
import { pageSize, Problem } from './protocol.mjs';

const { Client, auth, types } = cassandra;
const read = { prepare: true, consistency: types.consistencies.localQuorum };
const serial = { ...read, serialConsistency: types.consistencies.localSerial };
const row = 'SELECT head, sequence, message_id, author, body, accepted_at FROM timeline WHERE channel=? AND bucket=?';
const insert = 'INSERT INTO timeline (channel,bucket,position,sequence,message_id,author,body,accepted_at) VALUES (?,?,?,?,?,?,?,?)';
const advance = 'UPDATE timeline SET head=? WHERE channel=? AND bucket=? IF head=?';
const msg = (sequence) => 'm:' + String(sequence).padStart(10,'0');

export async function openStore(env = process.env) {
  const keyspace = env.SHIFT_KEYSPACE ?? 'shift_channel';
  if (!/^[a-z][a-z0-9_]{2,35}$/.test(keyspace)) throw new Error('Invalid keyspace.');
  const settings = {
    contactPoints: (env.SHIFT_CQL_HOSTS ?? '127.0.0.1').split(','),
    protocolOptions: { port: Number(env.SHIFT_CQL_PORT ?? 19142), maxVersion: types.protocolVersion.v4 },
    localDataCenter: env.SHIFT_CQL_DC ?? 'datacenter1',
    socketOptions: { connectTimeout: 3000, readTimeout: 5000 },
  };
  if (env.SHIFT_CQL_USER && env.SHIFT_CQL_PASSWORD) {
    settings.authProvider = new auth.PlainTextAuthProvider(env.SHIFT_CQL_USER,env.SHIFT_CQL_PASSWORD);
  }
  if (env.SHIFT_CQL_CA) {
    settings.sslOptions = { ca: [await readFile(env.SHIFT_CQL_CA)], rejectUnauthorized: true };
  }
  const client = new Client({ ...settings, keyspace });
  return {
    async append(message, author) {
      const { channel, bucket, id, body } = message;
      const index = 'i:' + id;
      for (let attempt = 0; attempt < 12; attempt++) {
        const existing = (await client.execute(row + ' AND position=?',[channel,bucket,index],read)).first();
        if (existing) {
          if (existing.author !== author || existing.body !== body) throw new Problem(409,'conflict');
          return { message: decode(channel,bucket,existing), created: false };
        }
        const partition = (await client.execute('SELECT head FROM timeline WHERE channel=? AND bucket=? LIMIT 1',
          [channel,bucket],read)).first();
        const previous = partition?.head ?? null;
        const sequence = (previous ?? 0) + 1;
        const acceptedAt = new Date();
        const details = [sequence,id,author,body,acceptedAt];
        const result = await client.batch([
          { query: advance, params: [sequence,channel,bucket,previous] },
          { query: insert + ' IF NOT EXISTS', params: [channel,bucket,index,...details] },
          { query: insert, params: [channel,bucket,msg(sequence),...details] },
        ],serial);
        if (result.wasApplied()) {
          return { created: true, message: { channel,bucket,id,body,author,sequence,acceptedAt: acceptedAt.toISOString() } };
        }
        await setTimeout(8 * (attempt + 1));
      }
      throw new Problem(503,'unavailable');
    },
    async changes({channel,partitionStarts}) {
      const windows = await Promise.all(partitionStarts.map(async ([bucket,after]) => {
        const result = await client.execute(
          row + ' AND position>? AND position<? LIMIT ?', [channel,bucket,msg(after),'n:',pageSize+1], read);
        return { bucket, more: result.rows.length > pageSize,
          messages: result.rows.slice(0,pageSize).map((entry) => decode(channel,bucket,entry)),
        };
      }));
      return { windows };
    },
    async ready() { await client.connect(); },
    close: () => client.shutdown(),
  };
}

function decode(channel,bucket,row) {
  return { channel,bucket,id:row.message_id,sequence:row.sequence,author:row.author,
    body:row.body,acceptedAt:row.accepted_at.toISOString() };
}

export async function createFixture(env = process.env) {
  const keyspace = env.SHIFT_KEYSPACE ?? 'shift_channel';
  const host = env.SHIFT_CQL_HOSTS ?? '127.0.0.1';
  if (!/^[a-z][a-z0-9_]{2,35}$/.test(keyspace) || host !== '127.0.0.1') {
    throw new Error('Use fixture setup only with a loopback CQL endpoint.');
  }
  const client = new Client({
    contactPoints:[host], localDataCenter:env.SHIFT_CQL_DC ?? 'datacenter1',
    protocolOptions:{port:Number(env.SHIFT_CQL_PORT ?? 19142),maxVersion:types.protocolVersion.v4},
    socketOptions:{connectTimeout:2000,readTimeout:5000},
  });
  try {
    await client.execute(`CREATE KEYSPACE IF NOT EXISTS ${keyspace}
      WITH replication = {'class':'NetworkTopologyStrategy','replication_factor':1}
      AND tablets = {'enabled':false}`);
    await client.execute(`USE ${keyspace}`);
    await client.execute(await readFile(new URL('schema.cql',import.meta.url),'utf8'));
  } finally {
    await client.shutdown();
  }
}
