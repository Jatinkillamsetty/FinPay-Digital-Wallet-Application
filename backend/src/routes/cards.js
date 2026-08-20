'use strict';

const express = require('express');
const cardService = require('../services/cardService');
const validate = require('../middleware/validate');
const { requireAuth } = require('../middleware/auth');
const { asyncHandler } = require('../middleware/errorHandler');
const {
  createCardSchema,
  updateCardControlsSchema,
  freezeSchema,
} = require('../utils/validators');

const router = express.Router();
router.use(requireAuth);

router.get(
  '/',
  asyncHandler(async (req, res) => {
    const cards = await cardService.listCards(req.user.id);
    res.json({ cards });
  })
);

router.post(
  '/',
  validate(createCardSchema),
  asyncHandler(async (req, res) => {
    const card = await cardService.createCard(req.user.id, req.body);
    res.status(201).json({ card });
  })
);

router.patch(
  '/:id/freeze',
  validate(freezeSchema),
  asyncHandler(async (req, res) => {
    const card = await cardService.setCardFrozen(req.user.id, req.params.id, req.body.isFrozen);
    res.json({ card });
  })
);

router.patch(
  '/:id/controls',
  validate(updateCardControlsSchema),
  asyncHandler(async (req, res) => {
    const card = await cardService.updateCardControls(req.user.id, req.params.id, req.body);
    res.json({ card });
  })
);

router.delete(
  '/:id',
  asyncHandler(async (req, res) => {
    await cardService.deleteCard(req.user.id, req.params.id);
    res.status(204).send();
  })
);

module.exports = router;
