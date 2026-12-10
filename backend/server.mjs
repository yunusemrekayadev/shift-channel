import { createServer } from 'node:http';
import { pathToFileURL } from 'node:url';
import { WebSocket, WebSocketServer } from 'ws';
import { buckets, changeInput, members, Problem, sendInput } from './protocol.mjs';
import { openStore } from './scylla.mjs';

async function json(req) {
  if (req.headers['content-type']?.split(';')[0].trim() !== 'application/json') {
    throw new Problem(415,'invalid');
  }
  let size = 0;
  const chunks = [];
  for await (const chunk of req) {
    size += chunk.length;
    if (size > 8192) throw new Problem(413,'invalid');
    chunks.push(chunk);
  }
  try {
    return JSON.parse(new TextDecoder('utf-8',{fatal:true}).decode(Buffer.concat(chunks)));
  } catch {
    throw new Problem(400,'invalid');
  }
}

export function api(store, config) {
  const identify = members(config);
  const hub = new WebSocketServer({noServer:true,maxPayload:64,perMessageDeflate:false});
  function notify(channel) {
    const event = JSON.stringify({ channel });
    for (const client of hub.clients) {
      if (client.readyState !== WebSocket.OPEN) continue;
      if (client.bufferedAmount > 4096) {
        client.terminate();
      } else {
        client.send(event);
      }
    }
  }
  const server = createServer({headersTimeout:6000,requestTimeout:12000},async(req,res) => {
    function send(status, data) {
      if (res.destroyed) return;
      res.writeHead(status,{'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store',
        'X-Content-Type-Options':'nosniff'});
      res.end(JSON.stringify(data));
    }
    try {
      if (req.url === '/health' && req.method === 'GET') return send(200,{ok:true});
      const member = identify(req.headers.authorization);
      if (req.url === '/v1/session' && req.method === 'GET') return send(200,{member,buckets:buckets()});
      if (req.url === '/v1/send' && req.method === 'POST') {
        const result = await store.append(sendInput(await json(req)),member);
        if (result.created) notify(result.message.channel);
        return send(200,{message:result.message});
      }
      if (req.url === '/v1/changes' && req.method === 'POST') {
        return send(200,await store.changes(changeInput(await json(req))));
      }
      return send(404,{code:'missing'});
    } catch (error) {
      if (error instanceof Problem) return send(error.status,{code:error.code});
      console.error('Shift API request failed', { type:error?.constructor?.name });
      return send(503,{code:'unavailable'});
    }
  });
  server.on('upgrade',(req,socket,head) => {
    socket.on('error',() => socket.destroy());
    try {
      if (req.url !== '/v1/events') throw new Problem(404,'missing');
      identify(req.headers.authorization);
      if (hub.clients.size >= 64) throw new Problem(503,'unavailable');
      hub.handleUpgrade(req,socket,head,(client) => {
        client.alive = true;
        client.on('pong',() => { client.alive = true; });
        client.on('message',() => client.close(1008));
        client.on('error',() => client.terminate());
        client.send(JSON.stringify({ type:'ready' }));
      });
    } catch (error) {
      const status = error instanceof Problem ? error.status : 400;
      socket.end(`HTTP/1.1 ${status} Rejected\r\nConnection: close\r\nContent-Length: 0\r\n\r\n`);
    }
  });
  const heartbeat = setInterval(() => {
    for (const client of hub.clients) {
      if (!client.alive) client.terminate();
      else if (client.readyState === WebSocket.OPEN) {
        client.alive = false;
        client.ping();
      }
    }
  },25000).unref();
  server.on('close',() => clearInterval(heartbeat));
  return { server, close() {
    for (const client of hub.clients) client.terminate();
    hub.close();
    return new Promise((resolve) => server.close(resolve));
  }};
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const store = await openStore();
  await store.ready();
  const gateway = api(store,process.env.SHIFT_MEMBERS);
  gateway.server.listen(Number(process.env.SHIFT_PORT ?? 8796),process.env.SHIFT_BIND ?? '127.0.0.1',
    () => console.log('Shift Channel API is listening.'));
  for (const signal of ['SIGINT','SIGTERM']) {
    process.once(signal,async() => { await gateway.close(); await store.close(); });
  }
}
