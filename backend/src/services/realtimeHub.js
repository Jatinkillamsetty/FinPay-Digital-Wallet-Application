'use strict';

const { WebSocketServer } = require('ws');
const { verifyAccessToken } = require('../middleware/auth');
const logger = require('../utils/logger');

class RealtimeHub {
  constructor() {
    this.wsClients = new Map(); // userId -> Set<WebSocket>
    this.sseClients = new Map(); // userId -> Set<Response>
    this.wss = null;
  }

  attachWebSocketServer(httpServer, path = '/ws') {
    this.wss = new WebSocketServer({ server: httpServer, path });

    this.wss.on('connection', (ws, req) => {
      try {
        const url = new URL(req.url, `http://${req.headers.host || 'localhost'}`);
        const token = url.searchParams.get('token');
        if (!token) {
          ws.close(4001, 'Missing token');
          return;
        }
        const payload = verifyAccessToken(token);
        const userId = payload.sub;
        this._addClient(this.wsClients, userId, ws);

        ws.send(
          JSON.stringify({
            event: 'connected',
            data: { userId, ts: new Date().toISOString() },
          })
        );

        ws.on('message', (raw) => {
          if (String(raw) === 'ping') {
            ws.send(JSON.stringify({ event: 'pong', data: { ts: Date.now() } }));
          }
        });

        ws.on('close', () => this._removeClient(this.wsClients, userId, ws));
        ws.on('error', () => this._removeClient(this.wsClients, userId, ws));
      } catch (err) {
        logger.warn('WebSocket auth failed', { reason: err.message });
        ws.close(4003, 'Unauthorized');
      }
    });

    logger.info('WebSocket realtime hub attached', { path });
  }

  registerSseClient(userId, res) {
    res.setHeader('Content-Type', 'text/event-stream');
    res.setHeader('Cache-Control', 'no-cache, no-transform');
    res.setHeader('Connection', 'keep-alive');
    res.flushHeaders?.();

    this._addClient(this.sseClients, userId, res);
    res.write(`event: connected\ndata: ${JSON.stringify({ userId, ts: new Date().toISOString() })}\n\n`);

    const keepAlive = setInterval(() => {
      if (!res.writableEnded) {
        res.write(`: heartbeat ${Date.now()}\n\n`);
      }
    }, 25_000);

    res.on('close', () => {
      clearInterval(keepAlive);
      this._removeClient(this.sseClients, userId, res);
    });
  }

  emitToUser(userId, event, data) {
    const payload = JSON.stringify({
      event,
      data: {
        ...data,
        ts: new Date().toISOString(),
      },
    });

    const sockets = this.wsClients.get(userId);
    if (sockets) {
      for (const ws of sockets) {
        if (ws.readyState === 1) {
          ws.send(payload);
        }
      }
    }

    const streams = this.sseClients.get(userId);
    if (streams) {
      for (const res of streams) {
        if (!res.writableEnded) {
          res.write(`event: ${event}\ndata: ${payload}\n\n`);
        }
      }
    }
  }

  emitBalanceUpdate(userId, walletSnapshot, reason = 'transaction') {
    this.emitToUser(userId, 'balance_updated', {
      balanceMinor: Number(walletSnapshot.balance_minor ?? walletSnapshot.balanceMinor),
      currency: walletSnapshot.currency,
      version: walletSnapshot.version,
      reason,
    });
  }

  getConnectedCount() {
    let count = 0;
    for (const set of this.wsClients.values()) count += set.size;
    for (const set of this.sseClients.values()) count += set.size;
    return count;
  }

  close() {
    if (this.wss) {
      this.wss.close();
      this.wss = null;
    }
  }

  _addClient(map, key, client) {
    if (!map.has(key)) map.set(key, new Set());
    map.get(key).add(client);
  }

  _removeClient(map, key, client) {
    const set = map.get(key);
    if (!set) return;
    set.delete(client);
    if (set.size === 0) map.delete(key);
  }
}

module.exports = new RealtimeHub();
