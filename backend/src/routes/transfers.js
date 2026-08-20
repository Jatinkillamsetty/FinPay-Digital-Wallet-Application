'use strict';

const express = require('express');
const transferService = require('../services/transferService');
const validate = require('../middleware/validate');
const { requireAuth } = require('../middleware/auth');
const { asyncHandler } = require('../middleware/errorHandler');
const { badRequest } = require('../utils/errors');
const {
  transferSchema,
  paymentRequestSchema,
  respondRequestSchema,
} = require('../utils/validators');

const router = express.Router();
router.use(requireAuth);

router.get(
  '/recipients/search',
  asyncHandler(async (req, res) => {
    const recipients = await transferService.searchRecipients(
      req.user.id,
      String(req.query.q || '')
    );
    res.json({ recipients });
  })
);

router.get(
  '/quote',
  asyncHandler(async (req, res) => {
    const recipientHandle = String(req.query.recipientHandle || '');
    const amountMinor = Number.parseInt(String(req.query.amountMinor || ''), 10);
    if (!recipientHandle || !Number.isSafeInteger(amountMinor) || amountMinor <= 0) {
      throw badRequest('Provide valid recipientHandle and positive integer amountMinor.');
    }
    const quote = await transferService.getQuote(req.user.id, { recipientHandle, amountMinor });
    res.json({ quote });
  })
);

router.post(
  '/',
  validate(transferSchema),
  asyncHandler(async (req, res) => {
    const idempotencyKey = req.body.idempotencyKey || req.headers['idempotency-key'];
    const result = await transferService.executeTransfer(req.user.id, {
      ...req.body,
      idempotencyKey: typeof idempotencyKey === 'string' ? idempotencyKey : undefined,
    });
    res.status(result.idempotentReplay ? 200 : 201).json(result);
  })
);

router.get(
  '/requests',
  asyncHandler(async (req, res) => {
    const requests = await transferService.listPaymentRequests(req.user.id);
    res.json({ requests });
  })
);

router.post(
  '/requests',
  validate(paymentRequestSchema),
  asyncHandler(async (req, res) => {
    const request = await transferService.createPaymentRequest(req.user.id, req.body);
    res.status(201).json({ request });
  })
);

router.post(
  '/requests/:id/respond',
  validate(respondRequestSchema),
  asyncHandler(async (req, res) => {
    const result = await transferService.respondPaymentRequest(
      req.user.id,
      req.params.id,
      req.body.action
    );
    res.json(result);
  })
);

module.exports = router;
