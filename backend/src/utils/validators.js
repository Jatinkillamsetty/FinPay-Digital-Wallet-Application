'use strict';

const { z } = require('zod');

const positiveMinor = z
  .number({ invalid_type_error: 'Amount must be a number in minor units.' })
  .int('Amount must be an integer (paise/cents).')
  .positive('Amount must be greater than zero.')
  .max(500_000_000, 'Amount exceeds maximum single transaction cap.');

const registerSchema = z.object({
  fullName: z.string().trim().min(2).max(100),
  email: z.string().trim().email().toLowerCase(),
  phone: z.string().trim().min(8).max(20).optional(),
  handle: z
    .string()
    .trim()
    .toLowerCase()
    .regex(/^[a-z0-9._-]{3,24}$/, 'Handle must be 3-24 lowercase alphanumeric chars.'),
  password: z
    .string()
    .min(8, 'Password must be at least 8 characters.')
    .max(128)
    .regex(/[A-Z]/, 'Password must include an uppercase letter.')
    .regex(/[0-9]/, 'Password must include a number.'),
  currency: z.enum(['INR', 'USD', 'EUR', 'GBP']).default('INR'),
});

const loginSchema = z.object({
  email: z.string().trim().email().toLowerCase(),
  password: z.string().min(1),
});

const refreshSchema = z.object({
  refreshToken: z.string().min(10),
});

const topupSchema = z.object({
  amountMinor: positiveMinor,
  source: z.string().trim().min(2).max(80).default('Linked Bank Account'),
  idempotencyKey: z.string().trim().min(6).max(120).optional(),
});

const withdrawSchema = z.object({
  amountMinor: positiveMinor,
  destination: z.string().trim().min(2).max(80).default('Primary Bank Account'),
  idempotencyKey: z.string().trim().min(6).max(120).optional(),
});

const limitsSchema = z.object({
  dailyLimitMinor: positiveMinor.optional(),
  singleLimitMinor: positiveMinor.optional(),
}).refine(
  (v) => v.dailyLimitMinor !== undefined || v.singleLimitMinor !== undefined,
  { message: 'Provide at least one limit to update.' }
);

const freezeSchema = z.object({
  isFrozen: z.boolean(),
});

const transferSchema = z.object({
  recipientHandle: z.string().trim().min(2).max(80),
  amountMinor: positiveMinor,
  category: z
    .enum([
      'transfer', 'food', 'shopping', 'bills', 'travel',
      'entertainment', 'health', 'salary', 'other',
    ])
    .default('transfer'),
  note: z.string().trim().max(180).default(''),
  idempotencyKey: z.string().trim().min(6).max(120).optional(),
});

const paymentRequestSchema = z.object({
  payerHandle: z.string().trim().min(2).max(80),
  amountMinor: positiveMinor,
  note: z.string().trim().max(180).default(''),
});

const respondRequestSchema = z.object({
  action: z.enum(['accept', 'decline', 'cancel']),
});

const createCardSchema = z.object({
  label: z.string().trim().min(2).max(40),
  brand: z.enum(['VISA', 'MASTERCARD']).default('VISA'),
  theme: z.enum(['obsidian', 'emerald', 'indigo', 'titanium']).default('obsidian'),
  monthlyLimitMinor: positiveMinor.default(5_000_000),
});

const updateCardControlsSchema = z.object({
  onlineEnabled: z.boolean().optional(),
  contactlessEnabled: z.boolean().optional(),
  internationalEnabled: z.boolean().optional(),
  monthlyLimitMinor: positiveMinor.optional(),
});

const createContactSchema = z.object({
  handle: z.string().trim().min(2).max(80),
  nickname: z.string().trim().max(40).optional(),
  isFavorite: z.boolean().default(false),
});

const preferencesSchema = z.object({
  themeMode: z.enum(['light', 'dark', 'system']).optional(),
  highContrast: z.boolean().optional(),
  reducedMotion: z.boolean().optional(),
  textScale: z.number().min(0.85).max(1.6).optional(),
  largeTouchTargets: z.boolean().optional(),
  simplifiedMode: z.boolean().optional(),
  verboseScreenReader: z.boolean().optional(),
  biometricLock: z.boolean().optional(),
  hideBalanceOnLaunch: z.boolean().optional(),
  personaPreset: z
    .enum(['standard', 'low_vision', 'screen_reader', 'motor_friendly', 'simple_mode'])
    .optional(),
});

module.exports = {
  registerSchema,
  loginSchema,
  refreshSchema,
  topupSchema,
  withdrawSchema,
  limitsSchema,
  freezeSchema,
  transferSchema,
  paymentRequestSchema,
  respondRequestSchema,
  createCardSchema,
  updateCardControlsSchema,
  createContactSchema,
  preferencesSchema,
};
