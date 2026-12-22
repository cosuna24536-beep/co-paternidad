import { config as loadDotEnv } from 'dotenv';
import { z } from 'zod';

loadDotEnv();

const envSchema = z.object({
  DATABASE_URL: z.string().url(),
  DB_SSL: z.enum(['true', 'false']).default('false'),
  AI_FEATURE_ENABLED: z.enum(['true', 'false'])
    .default('false')
    .transform((value) => value === 'true'),
  AI_ESSENTIAL_MONTHLY_CALLS: z.coerce.number().int().min(0).max(1000).default(10),
  AI_PLUS_MONTHLY_CALLS: z.coerce.number().int().min(0).max(1000).default(40),
  AI_PLUS_TRIAL_CALLS: z.coerce.number().int().min(0).max(1000).default(10),
  FREE_MONTHLY_EXPENSES: z.coerce.number().int().min(0).max(1000).default(5),
  GOOGLE_CLIENT_ID: z.string().min(10).optional(),
  HOST: z.string().default('0.0.0.0'),
  JWT_SECRET: z.string().min(32),
  GROQ_BASE_URL: z.string().url().default('https://api.groq.com/openai/v1'),
  GROQ_API_KEY: z.string().min(20).optional(),
  GROQ_MODEL: z.string().min(3).default('qwen/qwen3.8-27b'),
  GROQ_REQUEST_TIMEOUT_MS: z.coerce.number().int().min(1000).max(30000).default(15000),
  GEMINI_BASE_URL: z.string().url().default('https://generativelanguage.googleapis.com/v1beta/openai'),
  GEMINI_API_KEY: z.string().min(20).optional(),
  GEMINI_MODEL: z.string().min(3).default('gemini-2.5-flash'),
  GEMINI_REQUEST_TIMEOUT_MS: z.coerce.number().int().min(1000).max(30000).default(10000),
  GEMINI_MAX_ATTEMPTS: z.coerce.number().int().min(1).max(5).default(3),
  GEMINI_RETRY_INITIAL_DELAY_MS: z.coerce.number().int().min(100).max(5000).default(500),
  GEMINI_RETRY_MAX_DELAY_MS: z.coerce.number().int().min(500).max(15000).default(4000),
  GEMINI_TOTAL_TIMEOUT_MS: z.coerce.number().int().min(2000).max(60000).default(20000),
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  PORT: z.coerce.number().int().positive().default(8080),
  PUBLIC_WEB_BASE_URL: z.string().url().default('https://coparentingmx.com'),
  FIREBASE_PROJECT_ID: z.string().default('co-paternidad'),
  FIREBASE_SERVER_KEY: z.string().min(10).optional(),
  GOOGLE_APPLICATION_CREDENTIALS: z.string().optional(),
  GOOGLE_NL_API_KEY: z.string().min(10).optional(),
  REVENUECAT_WEBHOOK_AUTH_HEADER: z.string().min(16),
  UPLOAD_ROOT: z.string().default('./uploads'),
  SMTP_HOST: z.string().min(3).optional(),
  SMTP_PORT: z.coerce.number().int().min(1).max(65535).default(465),
  SMTP_USER: z.string().min(3).optional(),
  SMTP_PASS: z.string().min(1).optional(),
  SMTP_FROM: z.string().email().optional(),
  REVIEWER_PASSWORD: z.string().min(1).optional(),
  REVIEWER_PASSWORD_2: z.string().min(1).optional(),
  PASSWORD_RESET_TTL_MINUTES: z.coerce.number().int().min(5).max(120).default(30),
  APP_ANDROID_MIN_VERSION: z.string().regex(/^\d+\.\d+\.\d+$/).default('1.0.0'),
});

export const env = envSchema.parse(process.env);
