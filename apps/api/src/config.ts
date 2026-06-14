import { config as loadDotEnv } from 'dotenv';
import { z } from 'zod';

loadDotEnv();

const envSchema = z.object({
  DATABASE_URL: z.string().url(),
  DB_SSL: z.enum(['true', 'false']).default('false'),
  GOOGLE_CLIENT_ID: z.string().min(10).optional(),
  HOST: z.string().default('0.0.0.0'),
  JWT_SECRET: z.string().min(32),
  NVIDIA_API_KEY: z.string().min(20).optional(),
  NVIDIA_API_MODEL: z.string().min(3).default('nvidia/llama-3.3-nemotron-super-49b-v1'),
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  PORT: z.coerce.number().int().positive().default(8080),
  PUBLIC_WEB_BASE_URL: z.string().url().default('https://coparentingmx.com'),
  REVENUECAT_WEBHOOK_AUTH_HEADER: z.string().min(16),
  UPLOAD_ROOT: z.string().default('./uploads')
});

export const env = envSchema.parse(process.env);
