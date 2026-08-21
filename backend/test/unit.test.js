'use strict';

const { describe, it } = require('node:test');
const assert = require('node:assert/strict');
const {
  calculateFeeMinor,
  formatMinor,
  generateReferenceCode,
  hashToken,
} = require('../src/utils/money');
const {
  registerSchema,
  transferSchema,
  preferencesSchema,
} = require('../src/utils/validators');
const {
  signAccessToken,
  verifyAccessToken,
  signRefreshToken,
  verifyRefreshToken,
} = require('../src/middleware/auth');

describe('FinPay Money & Security Utilities', () => {
  it('calculates basis-point fees accurately in integer minor units', () => {
    assert.equal(calculateFeeMinor(100000, 0), 0);
    assert.equal(calculateFeeMinor(100000, 150), 1500);
    assert.equal(calculateFeeMinor(25050, 25), 63);
    assert.throws(() => calculateFeeMinor(-100, 10));
    assert.throws(() => calculateFeeMinor(10.5, 10));
  });

  it('formats currency minor units cleanly', () => {
    assert.equal(formatMinor(14852050, 'INR'), '₹1,48,520.50');
    assert.equal(formatMinor(2500, 'USD'), '$25.00');
  });

  it('generates prefixed reference codes and deterministic SHA-256 hashes', () => {
    const ref = generateReferenceCode('FP');
    assert.match(ref, /^FP-[A-F0-9]{8}$/);
    assert.equal(hashToken('abc'), hashToken('abc'));
    assert.notEqual(hashToken('abc'), hashToken('abd'));
  });
});

describe('JWT Authentication Tokens', () => {
  const sampleUser = {
    id: '00000000-0000-4000-8000-000000000001',
    email: 'jatin@finpay.app',
    finpay_handle: 'jatin',
  };

  it('signs and verifies access tokens and rejects wrong token types', () => {
    const access = signAccessToken(sampleUser);
    const decoded = verifyAccessToken(access);
    assert.equal(decoded.sub, sampleUser.id);
    assert.equal(decoded.handle, 'jatin');
    assert.equal(decoded.type, 'access');
    assert.throws(() => verifyRefreshToken(access));
  });

  it('signs and verifies refresh tokens and rejects them as access tokens', () => {
    const refresh = signRefreshToken(sampleUser);
    const decoded = verifyRefreshToken(refresh);
    assert.equal(decoded.sub, sampleUser.id);
    assert.equal(decoded.type, 'refresh');
    assert.throws(() => verifyAccessToken(refresh));
  });
});

describe('Zod Request Validation', () => {
  it('accepts valid registration payload and rejects weak passwords', () => {
    const ok = registerSchema.safeParse({
      fullName: 'Jatin Killamsetty',
      email: 'JATIN@FINPAY.APP',
      handle: 'jatin_k',
      password: 'StrongPassword9',
    });
    assert.equal(ok.success, true);
    assert.equal(ok.data.email, 'jatin@finpay.app');

    const weak = registerSchema.safeParse({
      fullName: 'Test User',
      email: 'test@finpay.app',
      handle: 'testuser',
      password: 'weak',
    });
    assert.equal(weak.success, false);
  });

  it('enforces integer minor units for transfers', () => {
    assert.equal(
      transferSchema.safeParse({ recipientHandle: '@ananya', amountMinor: 50000 }).success,
      true
    );
    assert.equal(
      transferSchema.safeParse({ recipientHandle: '@ananya', amountMinor: 50.25 }).success,
      false
    );
    assert.equal(
      transferSchema.safeParse({ recipientHandle: '@ananya', amountMinor: -100 }).success,
      false
    );
  });

  it('validates WCAG accessibility preference bounds', () => {
    assert.equal(
      preferencesSchema.safeParse({
        highContrast: true,
        reducedMotion: true,
        textScale: 1.35,
        personaPreset: 'low_vision',
      }).success,
      true
    );
    assert.equal(
      preferencesSchema.safeParse({ textScale: 3.0 }).success,
      false
    );
  });
});
