'use strict';

const logger = require('../utils/logger');
const { AppError } = require('../utils/errors');
const env = require('../config/env');

function notFoundHandler(req, res) {
  res.status(404).json({
    error: {
      code: 'ROUTE_NOT_FOUND',
      message: `Endpoint ${req.method} ${req.originalUrl} does not exist.`,
    },
  });
}

function errorHandler(err, req, res, _next) {
  if (err instanceof AppError) {
    return res.status(err.statusCode).json({
      error: {
        code: err.code,
        message: err.message,
        ...(err.details ? { details: err.details } : {}),
      },
    });
  }

  // PostgreSQL unique violation
  if (err && err.code === '23505') {
    return res.status(409).json({
      error: {
        code: 'DUPLICATE_RESOURCE',
        message: 'A resource with those unique attributes already exists.',
      },
    });
  }

  // PostgreSQL check constraint violation
  if (err && err.code === '23514') {
    return res.status(422).json({
      error: {
        code: 'CONSTRAINT_VIOLATION',
        message: 'Operation violates wallet integrity rules.',
      },
    });
  }

  logger.error('Unhandled server error', {
    method: req.method,
    path: req.originalUrl,
    message: err?.message,
    stack: env.isProd ? undefined : err?.stack,
  });

  return res.status(500).json({
    error: {
      code: 'INTERNAL_SERVER_ERROR',
      message: env.isProd
        ? 'An unexpected error occurred. Please try again.'
        : err?.message || 'Internal server error',
    },
  });
}

const asyncHandler = (fn) => (req, res, next) =>
  Promise.resolve(fn(req, res, next)).catch(next);

module.exports = {
  notFoundHandler,
  errorHandler,
  asyncHandler,
};
