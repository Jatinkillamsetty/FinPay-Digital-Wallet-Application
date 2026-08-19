'use strict';

const db = require('../db/pool');
const { notFound, badRequest } = require('../utils/errors');

async function listContacts(userId) {
  const { rows } = await db.query(
    `SELECT c.id, c.nickname, c.is_favorite, u.id AS user_id, u.full_name, u.finpay_handle, u.avatar_color
     FROM contacts c
     JOIN users u ON u.id = c.contact_id
     WHERE c.owner_id = $1
     ORDER BY c.is_favorite DESC, u.full_name ASC`,
    [userId]
  );
  return rows.map((r) => ({
    id: r.id,
    userId: r.user_id,
    fullName: r.full_name,
    nickname: r.nickname,
    handle: r.finpay_handle,
    avatarColor: r.avatar_color,
    isFavorite: r.is_favorite,
  }));
}

async function addContact(userId, { handle, nickname, isFavorite }) {
  const cleaned = handle.replace(/^@/, '').trim();
  const target = await db.query(
    'SELECT id, full_name, finpay_handle, avatar_color FROM users WHERE LOWER(finpay_handle) = LOWER($1) OR LOWER(email) = LOWER($1)',
    [cleaned]
  );
  if (!target.rows[0]) throw notFound('User handle not found.');
  if (target.rows[0].id === userId) throw badRequest('Cannot add yourself as a contact.');

  const { rows } = await db.query(
    `INSERT INTO contacts (owner_id, contact_id, nickname, is_favorite)
     VALUES ($1, $2, $3, $4)
     ON CONFLICT (owner_id, contact_id)
     DO UPDATE SET nickname = COALESCE(EXCLUDED.nickname, contacts.nickname), is_favorite = EXCLUDED.is_favorite
     RETURNING id, nickname, is_favorite`,
    [userId, target.rows[0].id, nickname || null, Boolean(isFavorite)]
  );
  return {
    id: rows[0].id,
    userId: target.rows[0].id,
    fullName: target.rows[0].full_name,
    nickname: rows[0].nickname,
    handle: target.rows[0].finpay_handle,
    avatarColor: target.rows[0].avatar_color,
    isFavorite: rows[0].is_favorite,
  };
}

async function deleteContact(userId, contactId) {
  const { rowCount } = await db.query(
    'DELETE FROM contacts WHERE id = $1 AND owner_id = $2',
    [contactId, userId]
  );
  if (rowCount === 0) throw notFound('Contact not found.');
}

async function listNotifications(userId) {
  const { rows } = await db.query(
    `SELECT id, title, body, kind, is_read, metadata, created_at
     FROM notifications
     WHERE user_id = $1
     ORDER BY created_at DESC
     LIMIT 50`,
    [userId]
  );
  return rows.map((r) => ({
    id: r.id,
    title: r.title,
    body: r.body,
    kind: r.kind,
    isRead: r.is_read,
    metadata: r.metadata || {},
    createdAt: r.created_at,
  }));
}

async function markNotificationRead(userId, id) {
  const { rows } = await db.query(
    'UPDATE notifications SET is_read = TRUE WHERE id = $1 AND user_id = $2 RETURNING id, is_read',
    [id, userId]
  );
  if (!rows[0]) throw notFound('Notification not found.');
  return { id: rows[0].id, isRead: rows[0].is_read };
}

async function markAllNotificationsRead(userId) {
  await db.query('UPDATE notifications SET is_read = TRUE WHERE user_id = $1 AND is_read = FALSE', [userId]);
}

function mapPrefs(r) {
  return {
    themeMode: r.theme_mode,
    highContrast: r.high_contrast,
    reducedMotion: r.reduced_motion,
    textScale: Number(r.text_scale),
    largeTouchTargets: r.large_touch_targets,
    simplifiedMode: r.simplified_mode,
    verboseScreenReader: r.verbose_screen_reader,
    biometricLock: r.biometric_lock,
    hideBalanceOnLaunch: r.hide_balance_on_launch,
    personaPreset: r.persona_preset,
    updatedAt: r.updated_at,
  };
}

async function getPreferences(userId) {
  const { rows } = await db.query('SELECT * FROM user_preferences WHERE user_id = $1', [userId]);
  if (!rows[0]) {
    const inserted = await db.query(
      'INSERT INTO user_preferences (user_id) VALUES ($1) RETURNING *',
      [userId]
    );
    return mapPrefs(inserted.rows[0]);
  }
  return mapPrefs(rows[0]);
}

async function updatePreferences(userId, patch) {
  const current = await getPreferences(userId);
  const { rows } = await db.query(
    `UPDATE user_preferences
     SET theme_mode = $1,
         high_contrast = $2,
         reduced_motion = $3,
         text_scale = $4,
         large_touch_targets = $5,
         simplified_mode = $6,
         verbose_screen_reader = $7,
         biometric_lock = $8,
         hide_balance_on_launch = $9,
         persona_preset = $10,
         updated_at = NOW()
     WHERE user_id = $11
     RETURNING *`,
    [
      patch.themeMode ?? current.themeMode,
      patch.highContrast ?? current.highContrast,
      patch.reducedMotion ?? current.reducedMotion,
      patch.textScale ?? current.textScale,
      patch.largeTouchTargets ?? current.largeTouchTargets,
      patch.simplifiedMode ?? current.simplifiedMode,
      patch.verboseScreenReader ?? current.verboseScreenReader,
      patch.biometricLock ?? current.biometricLock,
      patch.hideBalanceOnLaunch ?? current.hideBalanceOnLaunch,
      patch.personaPreset ?? current.personaPreset,
      userId,
    ]
  );
  return mapPrefs(rows[0]);
}

module.exports = {
  listContacts,
  addContact,
  deleteContact,
  listNotifications,
  markNotificationRead,
  markAllNotificationsRead,
  getPreferences,
  updatePreferences,
};
