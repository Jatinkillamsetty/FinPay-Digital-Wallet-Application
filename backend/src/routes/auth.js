'use strict';

const express = require('express');
const authService = require('../services/authService');
const walletService = require('../services/walletService');
const socialService = require('../services/socialService');
const validate = require('../middleware/validate');
const { requireAuth } = require('../middleware/auth');
const { authLimiter } = require('../middleware/rateLimiter');
const { asyncHandler } = require('../middleware/errorHandler');
const { registerSchema, loginSchema, refreshSchema } = require('../utils/validators');

const router = express.Router();

router.post(
  '/register',
  authLimiter,
  validate(registerSchema),
  asyncHandler(async (req, res) => {
    const result = await authService.register(req.body, req.headers['user-agent']);
    res.status(201).json(result);
  })
);

router.post(
  '/login',
  authLimiter,
  validate(loginSchema),
  asyncHandler(async (req, res) => {
    const result = await authService.login(req.body, req.headers['user-agent']);
    res.json(result);
  })
);

router.post(
  '/refresh',
  authLimiter,
  validate(refreshSchema),
  asyncHandler(async (req, res) => {
    const result = await authService.refresh(req.body.refreshToken, req.headers['user-agent']);
    res.json(result);
  })
);

router.post(
  '/logout',
  asyncHandler(async (req, res) => {
    await authService.logout(req.body?.refreshToken);
    res.status(204).send();
  })
);

router.get(
  '/me',
  requireAuth,
  asyncHandler(async (req, res) => {
    const [user, wallet, preferences] = await Promise.all([
      authService.getProfile(req.user.id),
      walletService.getWalletByUserId(req.user.id),
      socialService.getPreferences(req.user.id),
    ]);
    res.json({ user, wallet, preferences });
  })
);

module.exports = router;
