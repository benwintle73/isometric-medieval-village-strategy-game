// Stands in for Supabase Realtime, for the tests: joins, broadcasts, heartbeats. node tools/mock_hub.mjs [port]
import http from 'node:http'; import crypto from 'node:crypto'
const port = +(process.argv[2] || 8911), all = new Set(); let count = 0
const frame = s => { const b = Buffer.from(s), n = b.length; let h
  if (n < 126) h = Buffer.from([0x81, n]); else if (n < 65536) { h = Buffer.alloc(4); h[0] = 0x81; h[1] = 126; h.writeUInt16BE(n, 2) } else { h = Buffer.alloc(10); h[0] = 0x81; h[1] = 127; h.writeBigUInt64BE(BigInt(n), 2) }
  return Buffer.concat([h, b]) }
const srv = http.createServer((q, r) => r.end(String(count)))
srv.on('upgrade', (q, sock) => {
  const a = crypto.createHash('sha1').update(q.headers['sec-websocket-key'] + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest('base64')
  sock.write(`HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ${a}\r\n\r\n`)
  const me = { topics: new Set(), send: m => sock.writable && sock.write(frame(JSON.stringify(m))) }; all.add(me); let buf = Buffer.alloc(0), part = ''
  sock.on('close', () => all.delete(me)); sock.on('error', () => all.delete(me))
  sock.on('data', d => { buf = Buffer.concat([buf, d])
    for (;;) { if (buf.length < 2) return; let n = buf[1] & 127, o = 2; if (n === 126) { if (buf.length < 4) return; n = buf.readUInt16BE(2); o = 4 } else if (n === 127) { if (buf.length < 10) return; n = Number(buf.readBigUInt64BE(2)); o = 10 }
      if (buf.length < o + 4 + n) return; const k = buf.subarray(o, o + 4), p = Buffer.from(buf.subarray(o + 4, o + 4 + n)); for (let i = 0; i < n; i++) p[i] ^= k[i & 3]
      const op = buf[0] & 15, fin = buf[0] & 128; buf = buf.subarray(o + 4 + n); if (op === 8) { sock.end(); return } if (op > 2) continue
      part += p.toString('latin1'); if (!fin) continue; const m = JSON.parse(Buffer.from(part, 'latin1').toString()); part = ''; count++
      const ok = () => me.send({ topic: m.topic, event: 'phx_reply', ref: m.ref, payload: { status: 'ok', response: {} } })
      if (m.event === 'phx_join') { me.topics.add(m.topic); ok() } else if (m.event === 'phx_leave') { me.topics.delete(m.topic); ok() } else if (m.event === 'heartbeat') ok()
      else if (m.event === 'broadcast' && me.topics.has(m.topic)) for (const c of all) if (c !== me && c.topics.has(m.topic)) c.send({ topic: m.topic, event: 'broadcast', ref: null, payload: m.payload }) } })
})
srv.listen(port, () => console.log('hub on', port))
