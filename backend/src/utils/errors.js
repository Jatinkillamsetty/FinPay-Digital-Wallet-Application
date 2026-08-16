'use strict';

class AppError extends Error {
  constructor(statusCode, code, message, details = undefined) {
    super(message);
    this.name = 'AppError';
    this.statusCode = statusCode;
    this.code = code;
    this.details = details;
    this.isOperational = true;
    Error.captureStackTrace(this, this.constructor);
  }
}

const badRequest = (message, code = 'BAD_REQUEST', details) =>
  new AppError(400, code, message, details);

const unauthorized = (message = 'Authentication required.', code = 'UNAUTHORIZED') =>
  new AppError(401, code, message);

const forbidden = (message = 'You do not have permission to perform this action.', code = 'FORBIDDEN') =>
  new AppError(403, code, message);

const notFound = (message = 'Resource not found.', code = 'NOT_FOUND') =>
  new AppError(404, code, message);

const conflict = (message, code = 'CONFLICT') =>
  new AppError(409, code, message);

const unprocessable = (message, code = 'UNPROCESSABLE_ENTITY', details) =>
  new AppError(422, code, message, details);

module.exports = {
  AppError,
  badRequest,
  unauthorized,
  forbidden,
  notFound,
  conflict,
  unprocessable,
};
