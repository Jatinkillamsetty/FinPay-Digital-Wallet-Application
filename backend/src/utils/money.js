'use strict';

const crypto = require('crypto');

const CURRENCY_SYMBOLS = {
  INR: '₹',
  USD: '$',
  EUR: '€',
  GBP: '£',
};

function generateReferenceCode(prefix = 'FP') {
  return `${prefix}-${crypto.randomBytes(4).toString('hex').toUpperCase()}`;
}

function calculateFeeMinor(amountMinor, feeBps = 0) {
  if (!Number.isSafeInteger(amountMinor) || amountMinor <= 0) {
    throw new Error('amountMinor must be a positive safe integer.');
  }
  if (feeBps <= 0) return 0;
  return Math.round((amountMinor * feeBps) / 10_000);
}

function formatMinor(amountMinor, currency = 'INR') {
  const symbol = CURRENCY_SYMBOLS[currency] || `${currency} `;
  const value = (Number(amountMinor) / 100).toLocaleString('en-IN', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2,
  });
  return `${symbol}${value}`;
}

function generateMaskedCard(brand = 'VISA') {
  const prefix = brand === 'MASTERCARD' ? '5' : '4';
  const last4 = String(crypto.randomInt(1000, 9999));
  return {
    last4,
    maskedNumber: `•••• •••• •••• ${last4}`,
    prefix,
  };
}

function hashToken(token) {
  return crypto.createHash('sha256').update(token).digest('hex');
}

module.exports = {
  CURRENCY_SYMBOLS,
  generateReferenceCode,
  calculateFeeMinor,
  formatMinor,
  generateMaskedCard,
  hashToken,
};
