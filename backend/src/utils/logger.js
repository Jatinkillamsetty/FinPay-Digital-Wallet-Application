'use strict';

const formatLog = (level, message, meta = {}) =>
  JSON.stringify({
    ts: new Date().toISOString(),
    level,
    msg: message,
    ...meta,
  });

const logger = {
  info: (msg, meta) => console.log(formatLog('info', msg, meta)),
  warn: (msg, meta) => console.warn(formatLog('warn', msg, meta)),
  error: (msg, meta) => console.error(formatLog('error', msg, meta)),
};

module.exports = logger;
