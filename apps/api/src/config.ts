import { config as loadDotEnv } from 'dotenv';
import { z } from 'zod';

loadDotEnv();

const envSchema = z.object({
  DATABASE_URL: z.string().url(),
  DB_SSL: z.enum(['true', 'false']).default('false'),
  AI_FEATURE_ENABLED: z.enum(['true', 'false'])
    .default('false')
    .transform((value) => value === 'true'),
  GOOGLE_CLIENT_ID: z.string().min(10).optional(),
  HOST: z.string().default('0.0.0.0'),
  JWT_SECRET: z.string().min(32),
  ALIBABA_BASE_URL: z.string().url()
    .default('https://dashscope-intl.aliyuncs.com/compatible-mode/v1'),
  ALIBABA_CLOUD_API_KEY: z.string().min(20).optional(),
  ALIBABA_MODEL: z.string().min(3).default('qwen3.5-plus-2026-02-15'),
  ALIBABA_REQUEST_TIMEOUT_MS: z.coerce.number().int().min(1000).max(30000).default(15000),
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  PORT: z.coerce.number().int().positive().default(8080),
  PUBLIC_WEB_BASE_URL: z.string().url().default('https://coparentingmx.com'),
  REVENUECAT_WEBHOOK_AUTH_HEADER: z.string().min(16),
  UPLOAD_ROOT: z.string().default('./uploads')
});

export const env = envSchema.parse(process.env);
