import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import { once } from 'node:events';
import test from 'node:test';
import { WebSocket } from 'ws';
import { buckets, changeInput, sendInput } from './protocol.mjs';
import { createFixture, openStore } from './scylla.mjs';
import { api } from './server.mjs';

const riley = randomBytes(32).toString('hex');
const morgan = randomBytes(32).toString('hex');
const auth = 'riley:' + riley + ',morgan:' + morgan;
const make = (body,channel='operations',day=buckets()[0]) =>
  ({ id:day+'-'+randomBytes(16).toString('hex'),channel,body });

async function serving(t,store) {
  const gateway = api(store,auth);
  gateway.server.listen(0,'127.0.0.1');
  await once(gateway.server,'listening');
  t.after(() => gateway.close());
  const base = '127.0.0.1:' + gateway.server.address().port;
  const call = async (path,body,key=riley) => {
    const res = await fetch('http://' + base + path, {
      method:body === undefined ? 'GET' : 'POST',
      headers:{'content-type':'application/json',authorization:'Bearer ' + key},
      body:JSON.stringify(body),
    });
    return { status:res.status,...await res.json() };
  };
  async function listen(key=riley) {
    const socket = new WebSocket('ws://' + base + '/v1/events',{headers:{Authorization:'Bearer ' + key}});
    const [ready] = await once(socket,'message');
    assert.deepEqual(JSON.parse(ready),{type:'ready'});
    return socket;
  }
  return {call,listen,base};
}

test('validates text and restricts day partitions to the active send window', () => {
  const now = Date.UTC(2026,11,11,1);
  const draft = make('  Valve closed.\r\nInspection due.  ','maintenance',buckets(now)[0]);
  assert.equal(sendInput(draft,now).body,'Valve closed.\nInspection due.');
  assert.equal(changeInput({channel:'maintenance',after:{20261210:5}},now).partitionStarts[1][1],5);
  assert.throws(() => sendInput({...draft,id:'20261201-'+'a'.repeat(32)},now),{status:422});
  for (const change of [{body:'x\u0000y'},{body:'a'.repeat(601)},{channel:'all'},{id:'../any'}]) {
    assert.throws(() => sendInput({...draft,...change},now),{status:400});
  }
  assert.throws(() => changeInput({channel:'operations',after:{20261210:-1}},now),{status:400});
});

test('authenticates HTTP and WebSocket requests and scopes the author to the member key', async (t) => {
  const gateway = await serving(t,{
    append:async(message,author)=>({created:true,message:{...message,author,sequence:1,acceptedAt:new Date().toISOString()}}),
  });
  assert.equal((await gateway.call('/v1/session',undefined,'invalid')).status,401);
  assert.equal((await gateway.call('/v1/session',undefined,morgan)).member,'morgan');
  const unauth = new WebSocket('ws://' + gateway.base + '/v1/events');
  const [,response] = await once(unauth,'unexpected-response');
  assert.equal(response.statusCode,401);
  response.resume();
  unauth.on('error',()=>{});
  unauth.terminate();

  const socket = await gateway.listen();
  const event = once(socket,'message');
  const draft = make('A new handover.');
  const result = await gateway.call('/v1/send',{...draft,author:'forged'},morgan);
  assert.equal(result.message.author,'morgan');
  const [data] = await event;
  assert.deepEqual(JSON.parse(data),{channel:'operations'});
  socket.close();
});

test('Scylla preserves idempotency, stable sequence pages, and catch-up after a socket gap',
  { skip:process.env.SHIFT_LIVE_TEST !== '1', timeout:90000 }, async (t) => {
    const env = {...process.env,SHIFT_KEYSPACE:'shift_channel_test'};
    await createFixture(env);
    const store = await openStore(env);
    t.after(() => store.close());
    const gateway = await serving(t,store);
    const current = buckets()[0];
    const previous = buckets()[1];
    const after = {};
    const read = () => gateway.call('/v1/changes',{channel:'operations',after});
    async function drain() {
      const results = [];
      while (true) {
        const response = await read();
        assert.equal(response.status,200);
        for (const window of response.windows) {
          for (const message of window.messages) {
            assert.equal(message.sequence,(after[window.bucket]??0)+1);
            after[window.bucket] = message.sequence;
            results.push(message);
          }
        }
        if (!response.windows.some((window)=>window.more)) return results;
      }
    }
    await drain();
    const socket = await gateway.listen();
    socket.close();
    await once(socket,'close');
    const same = make('Confirm east gate is open.');
    const duplicates = await Promise.all(Array.from({length:6},()=>gateway.call('/v1/send',same)));
    const first = duplicates[0].message;
    assert.equal(first.author,'riley');
    for (const result of duplicates) {
      assert.equal(result.status,200);
      assert.deepEqual(result.message,first);
    }
    assert.equal((await gateway.call('/v1/send',{...same,body:'Changed'})).status,409);
    assert.equal((await gateway.call('/v1/send',same,morgan)).status,409);
    const distinct = [same];
    for (let i=0;i<25;i++) {
      const item = make('Peer update ' + i,'operations',current);
      assert.equal((await gateway.call('/v1/send',item,morgan)).status,200);
      distinct.push(item);
    }
    const late = make('Previous shift posted after reconnect.','operations',previous);
    assert.equal((await gateway.call('/v1/send',late,morgan)).status,200);
    distinct.push(late);
    assert.equal((await read()).windows.find((window)=>window.bucket===current).more,true);
    const recovered = await drain();
    assert.deepEqual(new Set(recovered.map((message)=>message.id)),new Set(distinct.map((message)=>message.id)));
    assert.equal(recovered.length,distinct.length);
    const reconnected = await gateway.listen();
    const event = once(reconnected,'message');
    assert.equal((await gateway.call('/v1/send',make('Connected update.','maintenance'),morgan)).status,200);
    assert.deepEqual(JSON.parse((await event)[0]),{channel:'maintenance'});
    reconnected.close();
  });
