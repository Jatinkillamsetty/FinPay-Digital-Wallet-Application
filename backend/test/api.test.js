'use strict';

const { describe, it, before, after } = require('node:test');
const assert = require('node:assert/strict');
const { createApp } = require('../src/app');
const { signAccessToken } = require('../src/middleware/auth');

describe('HTTP API Security & Health Endpoints', () => {
  let server;
  let baseUrl;

  before(async () => {
    const app = createApp({
      healthCheck: async () => ({ ok: true, latencyMs: 1 }),
    });
    await new Promise((resolve) => {
      server = app.listen(0, () => {
        const addr = server.address();
        baseUrl = `http://127.0.0.1:${addr.port}`;
        resolve();
      });
    });
  });

  after(async () => {
    await new Promise((resolve) => server.close(resolve));
  });

  it('returns healthy status with security headers', async () => {
    const res = await fetch(`${baseUrl}/api/v1/health`);
    assert.equal(res.status, 200);
    assert.equal(res.headers.get('x-powered-by'), null);
    const body = await res.json();
    assert.equal(body.status, 'ok');
    assert.equal(body.database.ok, true);
  });

  it('blocks unauthenticated access to protected wallet endpoints', async () => {
    const res = await fetch(`${baseUrl}/api/v1/wallet`);
    assert.equal(res.status, 401);
    const body = await res.json();
    assert.equal(body.error.code, 'MISSING_TOKEN');
  });

  it('rejects invalid transfer payloads with 400 validation errors', async () => {
    const token = signAccessToken({
      id: '00000000-0000-4000-8000-000000000001',
      email: 'jatin@finpay.app',
      handle: 'jatin',
    });
    const res = await fetch(`${baseUrl}/api/v1/transfers`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${token}`,
      },
      body: JSON.stringify({ recipientHandle: 'a', amountMinor: -50 }),
    });
    assert.equal(res.status, 400);
    const body = await res.json();
    assert.equal(body.error.code, 'VALIDATION_ERROR');
    assert.ok(Array.isArray(body.error.details) && body.error.details.length >= 1);
  });

  it('returns structured 404 for unknown API routes', async () => {
    const res = await fetch(`${baseUrl}/api/v1/nonexistent`);
    assert.equal(res.status, 404);
    const body = await res.json();
    assert.equal(body.error.code, 'ROUTE_NOT_FOUND');
  });
});
