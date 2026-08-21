'use strict';

const http = require('http');
const { createApp } = require('./app');
const env = require('./config/env');
const db = require('./db/pool');
const realtimeHub = require('./services/realtimeHub');
const logger = require('./utils/logger');

const app = createApp();
const server = http.createServer(app);

realtimeHub.attachWebSocketServer(server, '/ws');

server.listen(env.port, () => {
  logger.info('FinPay API server started', {
    port: env.port,
    env: env.nodeEnv,
    healthUrl: `http://localhost:${env.port}/api/v1/health`,
    wsUrl: `ws://localhost:${env.port}/ws`,
  });
});

async function shutdown(signal) {
  logger.info(`Received ${signal}, shutting down gracefully...`);
  realtimeHub.close();
  server.close(async () => {
    await db.closePool();
    logger.info('FinPay API shutdown complete.');
    process.exit(0);
  });
  setTimeout(() => process.exit(1), 10_000).unref();
}

process.on('SIGINT', () => shutdown('SIGINT'));
process.on('SIGTERM', () => shutdown('SIGTERM'));
