'use strict';

const express = require('express');
const helmet = require('helmet');
const cors = require('cors');
const { apiLimiter } = require('./middleware/rateLimiter');
const { notFoundHandler, errorHandler } = require('./middleware/errorHandler');
const { requireAuth } = require('./middleware/auth');
const realtimeHub = require('./services/realtimeHub');
const db = require('./db/pool');
const env = require('./config/env');

const authRoutes = require('./routes/auth');
const walletRoutes = require('./routes/wallet');
const transferRoutes = require('./routes/transfers');
const transactionRoutes = require('./routes/transactions');
const cardRoutes = require('./routes/cards');
const socialRoutes = require('./routes/social');

function createApp(options = {}) {
  const app = express();
  const healthCheck = options.healthCheck || db.checkHealth;

  app.disable('x-powered-by');
  app.use(helmet());
  app.use(
    cors({
      origin: env.corsOrigin === '*' ? true : env.corsOrigin.split(',').map((s) => s.trim()),
      credentials: true,
    })
  );
  app.use(express.json({ limit: '1mb' }));
  app.use('/api', apiLimiter);

  app.get('/api/v1/health', async (_req, res) => {
    try {
      const dbStatus = await healthCheck();
      res.json({
        status: 'ok',
        service: 'finpay-api',
        version: '1.0.0',
        database: dbStatus,
        realtimeConnections: realtimeHub.getConnectedCount(),
        uptimeSeconds: Math.round(process.uptime()),
        timestamp: new Date().toISOString(),
      });
    } catch (err) {
      res.status(503).json({
        status: 'degraded',
        service: 'finpay-api',
        database: { ok: false, error: err.message },
      });
    }
  });

  // SSE stream for real-time balance updates (fallback alongside WebSocket /ws)
  app.get('/api/v1/stream', requireAuth, (req, res) => {
    realtimeHub.registerSseClient(req.user.id, res);
  });

  app.use('/api/v1/auth', authRoutes);
  app.use('/api/v1/wallet', walletRoutes);
  app.use('/api/v1/transfers', transferRoutes);
  app.use('/api/v1/transactions', transactionRoutes);
  app.use('/api/v1/cards', cardRoutes);
  app.use('/api/v1', socialRoutes);

  app.use(notFoundHandler);
  app.use(errorHandler);

  return app;
}

module.exports = { createApp };
