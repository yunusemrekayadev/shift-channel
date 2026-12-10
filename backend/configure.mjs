import { randomBytes } from 'node:crypto';
import { writeFile } from 'node:fs/promises';
import { setTimeout } from 'node:timers/promises';
import { createFixture } from './scylla.mjs';

if (process.argv.includes('--prepare')) {
  const users = ['riley','morgan'].map((name) => name + ':' + randomBytes(32).toString('hex'));
  const content = ['SHIFT_CQL_HOSTS=127.0.0.1','SHIFT_CQL_PORT=19142','SHIFT_CQL_DC=datacenter1',
    'SHIFT_KEYSPACE=shift_channel','SHIFT_PORT=8796','SHIFT_BIND=127.0.0.1','SHIFT_MEMBERS=' + users.join(',')].join('\n');
  try {
    await writeFile(new URL('.env',import.meta.url),content + '\n',{flag:'wx',mode:0o600});
    console.log('Created ignored fixture configuration.');
  } catch (error) {
    if (error.code !== 'EEXIST') throw error;
    console.log('Kept the existing fixture configuration.');
  }
} else {
  for (let attempt = 0; attempt < 24; attempt++) {
    try {
      await createFixture();
      console.log('The ScyllaDB timeline is ready.');
      break;
    } catch (error) {
      if (attempt === 23 || !['NoHostAvailableError','OperationTimedOutError'].includes(error.name)) throw error;
      await setTimeout(1000);
    }
  }
}
