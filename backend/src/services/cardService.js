'use strict';

const db = require('../db/pool');
const { notFound } = require('../utils/errors');
const { generateMaskedCard } = require('../utils/money');

function mapCard(row) {
  return {
    id: row.id,
    label: row.label,
    brand: row.brand,
    theme: row.theme,
    last4: row.last4,
    maskedNumber: row.masked_number,
    expiryMonth: row.expiry_month,
    expiryYear: row.expiry_year,
    isFrozen: row.is_frozen,
    onlineEnabled: row.online_enabled,
    contactlessEnabled: row.contactless_enabled,
    internationalEnabled: row.international_enabled,
    monthlyLimitMinor: Number(row.monthly_limit_minor),
    spentThisMonthMinor: Number(row.spent_this_month_minor),
    createdAt: row.created_at,
  };
}

async function listCards(userId) {
  const { rows } = await db.query(
    'SELECT * FROM virtual_cards WHERE user_id = $1 ORDER BY created_at ASC',
    [userId]
  );
  return rows.map(mapCard);
}

async function createCard(userId, { label, brand, theme, monthlyLimitMinor }) {
  const { last4, maskedNumber } = generateMaskedCard(brand);
  const now = new Date();
  const { rows } = await db.query(
    `INSERT INTO virtual_cards (user_id, label, brand, theme, last4, masked_number, expiry_month, expiry_year, monthly_limit_minor)
     VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
     RETURNING *`,
    [userId, label, brand, theme, last4, maskedNumber, now.getMonth() + 1, now.getFullYear() + 5, monthlyLimitMinor]
  );
  return mapCard(rows[0]);
}

async function setCardFrozen(userId, cardId, isFrozen) {
  const { rows } = await db.query(
    'UPDATE virtual_cards SET is_frozen = $1 WHERE id = $2 AND user_id = $3 RETURNING *',
    [isFrozen, cardId, userId]
  );
  if (!rows[0]) throw notFound('Virtual card not found.');
  return mapCard(rows[0]);
}

async function updateCardControls(userId, cardId, controls) {
  const existing = await db.query(
    'SELECT * FROM virtual_cards WHERE id = $1 AND user_id = $2',
    [cardId, userId]
  );
  if (!existing.rows[0]) throw notFound('Virtual card not found.');
  const card = existing.rows[0];

  const { rows } = await db.query(
    `UPDATE virtual_cards
     SET online_enabled = $1,
         contactless_enabled = $2,
         international_enabled = $3,
         monthly_limit_minor = $4
     WHERE id = $5 AND user_id = $6
     RETURNING *`,
    [
      controls.onlineEnabled ?? card.online_enabled,
      controls.contactlessEnabled ?? card.contactless_enabled,
      controls.internationalEnabled ?? card.international_enabled,
      controls.monthlyLimitMinor ?? card.monthly_limit_minor,
      cardId,
      userId,
    ]
  );
  return mapCard(rows[0]);
}

async function deleteCard(userId, cardId) {
  const { rowCount } = await db.query(
    'DELETE FROM virtual_cards WHERE id = $1 AND user_id = $2',
    [cardId, userId]
  );
  if (rowCount === 0) throw notFound('Virtual card not found.');
}

module.exports = {
  listCards,
  createCard,
  setCardFrozen,
  updateCardControls,
  deleteCard,
};
