'use strict';

const express = require('express');
const transactionService = require('../services/transactionService');
const { requireAuth } = require('../middleware/auth');
const { asyncHandler } = require('../middleware/errorHandler');

const router = express.Router();
router.use(requireAuth);

router.get(
  '/',
  asyncHandler(async (req, res) => {
    const data = await transactionService.listTransactions(req.user.id, req.query);
    res.json(data);
  })
);

router.get(
  '/analytics/summary',
  asyncHandler(async (req, res) => {
    const summary = await transactionService.getAnalyticsSummary(req.user.id, req.query.days);
    res.json({ summary });
  })
);

router.get(
  '/:id/receipt',
  asyncHandler(async (req, res) => {
    const receipt = await transactionService.getTransactionReceipt(req.user.id, req.params.id);
    res.json({ receipt });
  })
);

module.exports = router;
