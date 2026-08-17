'use strict';

const jwt = require('jsonwebtoken');
const env = require('../config/env');
const { unauthorized } = require('../utils/errors');

function signAccessToken(user) {
  return jwt.sign(
    {
      sub: user.id,
      email: user.email,
      handle: user.finpay_handle || user.handle,
      type: 'access',
    },
    env.jwtAccessSecret,
    { expiresIn: env.jwtAccessTtl }
  );
}

function signRefreshToken(user) {
  return jwt.sign(
    {
      sub: user.id,
      type: 'refresh',
    },
    env.jwtRefreshSecret,
    { expiresIn: env.jwtRefreshTtl }
  );
}

function verifyAccessToken(token) {
  const payload = jwt.verify(token, env.jwtAccessSecret);
  if (payload.type !== 'access') {
    throw unauthorized('Invalid token type.', 'INVALID_TOKEN');
  }
  return payload;
}

function verifyRefreshToken(token) {
  const payload = jwt.verify(token, env.jwtRefreshSecret);
  if (payload.type !== 'refresh') {
    throw unauthorized('Invalid refresh token.', 'INVALID_REFRESH_TOKEN');
  }
  return payload;
}

function requireAuth(req, _res, next) {
  const header = req.headers.authorization || '';
  const queryToken = req.query?.token;
  let token = null;

  if (header.startsWith('Bearer ')) {
    token = header.slice(7).trim();
  } else if (typeof queryToken === 'string' && queryToken.length > 0 && req.path === '/stream') {
    token = queryToken;
  }

  if (!token) {
    return next(unauthorized('Missing Bearer access token.', 'MISSING_TOKEN'));
  }

  try {
    const payload = verifyAccessToken(token);
    req.user = {
      id: payload.sub,
      email: payload.email,
      handle: payload.handle,
    };
    return next();
  } catch (err) {
    const isExpired = err?.name === 'TokenExpiredError';
    return next(
      unauthorized(
        isExpired ? 'Access token expired. Please refresh your session.' : 'Invalid access token.',
        isExpired ? 'TOKEN_EXPIRED' : 'INVALID_TOKEN'
      )
    );
  }
}

module.exports = {
  signAccessToken,
  signRefreshToken,
  verifyAccessToken,
  verifyRefreshToken,
  requireAuth,
};
