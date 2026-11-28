import net from 'node:net';
import { writeFileSync } from 'node:fs';

const [listenHost, listenPort, targetHost, targetPort, permittedPeer] = process.argv.slice(2);
const proxy = net.createServer((client) => {
  if (permittedPeer && client.remoteAddress !== permittedPeer) {
    client.destroy();
    return;
  }

  const upstream = net.createConnection({ host: targetHost, port: Number(targetPort) });
  client.on('error', () => upstream.destroy());
  upstream.on('error', () => client.destroy());
  client.setTimeout(60_000, () => client.destroy());
  client.pipe(upstream).pipe(client);
});

proxy.on('error', (error) => {
  console.error(`Backend forwarding failed (${error.code ?? 'network error'})`);
  process.exitCode = 1;
});
proxy.listen({ host: listenHost, port: Number(listenPort) }, () => {
  if (process.env.CHARITY_PROXY_PID_FILE) {
    writeFileSync(process.env.CHARITY_PROXY_PID_FILE, `${process.pid}\n`, { mode: 0o600 });
  }
});
