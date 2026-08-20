'use strict';

const express = require('express');
const walletService = require('../services/walletService');
const validate = require('../middleware/validate');
const { requireAuth } = require('../middleware/auth');
const { asyncHandler } = require('../middleware/errorHandler');
const {
  topupSchema,
  withdrawSchema,
  limitsSchema,
  freezeSchema,
} = require('../utils/validators');

const router = express.Router();
router.use(requireAuth);

router.get(
  '/',
  asyncHandler(async (req, res) => {
    const wallet = await walletService.getWalletByUserId(req.user.id);
    res.json({ wallet });
  })
);

router.get(
  '/balance',
  asyncHandler(async (req, res) => {
    const wallet = await walletService.getWalletByUserId(req.user.id);
    res.json({
      balanceMinor: wallet.balanceMinor,
      currency: wallet.currency,
      isFrozen: wallet.isFrozen,
      version: wallet.version,
    });
  })
);

router.post(
  '/topup',
  validate(topupSchema),
  asyncHandler(async (req, res) => {
    const result = await walletService.topup(req.user.id, req.body);
    res.status(201).json(result);
  })
);

router.post(
  '/withdraw',
  validate(withdrawSchema),
  asyncHandler(async (req, res) => {
    const result = await walletService.withdraw(req.user.id, req.body);
    res.status(201).json(result);
  })
);

router.patch(
  '/limits',
  validate(limitsSchema),
  asyncHandler(async (req, res) => {
    const wallet = await walletService.updateLimits(req.user.id, req.body);
    res.json({ wallet });
  })
);

router.patch(
  '/freeze',
  validate(freezeSchema),
  asyncHandler(async (req, res) => {
    const wallet = await walletService.setFrozen(req.user.id, req.body.isFrozen);
    res.json({ wallet });
  })
);

module.exports = router;
