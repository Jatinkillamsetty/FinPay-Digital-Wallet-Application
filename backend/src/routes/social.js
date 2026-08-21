'use strict';

const express = require('express');
const socialService = require('../services/socialService');
const validate = require('../middleware/validate');
const { requireAuth } = require('../middleware/auth');
const { asyncHandler } = require('../middleware/errorHandler');
const { createContactSchema, preferencesSchema } = require('../utils/validators');

const router = express.Router();

router.get(
  '/contacts',
  requireAuth,
  asyncHandler(async (req, res) => {
    const contacts = await socialService.listContacts(req.user.id);
    res.json({ contacts });
  })
);

router.post(
  '/contacts',
  requireAuth,
  validate(createContactSchema),
  asyncHandler(async (req, res) => {
    const contact = await socialService.addContact(req.user.id, req.body);
    res.status(201).json({ contact });
  })
);

router.delete(
  '/contacts/:id',
  requireAuth,
  asyncHandler(async (req, res) => {
    await socialService.deleteContact(req.user.id, req.params.id);
    res.status(204).send();
  })
);

router.get(
  '/notifications',
  requireAuth,
  asyncHandler(async (req, res) => {
    const notifications = await socialService.listNotifications(req.user.id);
    res.json({ notifications });
  })
);

router.patch(
  '/notifications/read-all',
  requireAuth,
  asyncHandler(async (req, res) => {
    await socialService.markAllNotificationsRead(req.user.id);
    res.status(204).send();
  })
);

router.patch(
  '/notifications/:id/read',
  requireAuth,
  asyncHandler(async (req, res) => {
    const notification = await socialService.markNotificationRead(req.user.id, req.params.id);
    res.json({ notification });
  })
);

router.get(
  '/preferences',
  requireAuth,
  asyncHandler(async (req, res) => {
    const preferences = await socialService.getPreferences(req.user.id);
    res.json({ preferences });
  })
);

router.patch(
  '/preferences',
  requireAuth,
  validate(preferencesSchema),
  asyncHandler(async (req, res) => {
    const preferences = await socialService.updatePreferences(req.user.id, req.body);
    res.json({ preferences });
  })
);

module.exports = router;
