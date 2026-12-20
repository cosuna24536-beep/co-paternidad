import { afterAll, afterEach, beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';
import jwt from 'jsonwebtoken';
import type { FastifyInstance } from 'fastify';

// Variables de entorno de prueba antes de cargar config/server (sin llaves reales).
process.env.NODE_ENV = 'test';
process.env.DATABASE_URL =
  process.env.DATABASE_URL || 'postgresql://postgres:postgres@localhost:5433/coparenting_audit';
process.env.JWT_SECRET =
  process.env.JWT_SECRET || '223eb96bee9ff08e274ec0d46fa55f4824299ef264d978dc00bf3d1cf8249a92';
process.env.REVENUECAT_WEBHOOK_AUTH_HEADER =
  process.env.REVENUECAT_WEBHOOK_AUTH_HEADER || 'Bearer test-secret';
process.env.AI_FEATURE_ENABLED = 'true';
process.env.GROQ_API_KEY = 'gsk_dummy_groq_test_key_0000000000000000';
process.env.GEMINI_API_KEY = 'gemini_dummy_test_key_0000000000000000';
process.env.GEMINI_MODEL = 'gemini-3.5-flash-lite';
process.env.GEMINI_MAX_ATTEMPTS = '3';
process.env.GEMINI_RETRY_INITIAL_DELAY_MS = '100';
process.env.GEMINI_RETRY_MAX_DELAY_MS = '500';
process.env.GEMINI_TOTAL_TIMEOUT_MS = '5000';

import {
  AiProviderError,
  type AiLogger,
  type AiProviderConfig,
  computeBackoffDelayMs,
  executeAiChatWithFallback,
  parseRetryAfterMs
} from '../src/aiClient.js';
import {
  aiChatGeminiResponseSchema,
  aiChatResponseFormat,
  biffSwapGeminiResponseSchema,
  biffSwapResponseFormat,
  toneCheckGeminiResponseSchema,
  toneCheckResponseFormat
} from '../src/aiSchemas.js';

const FAMILY_ID = '11111111-1111-4111-8111-111111111111';
const USER_ID = '22222222-2222-4222-8222-222222222222';

function makeTestConfig(overrides: Partial<AiProviderConfig> = {}): AiProviderConfig {
  return {
    groqBaseUrl: 'https://api.groq.com/openai/v1',
    groqApiKey: 'gsk_dummy_groq_test_key_0000000000000000',
    groqModel: 'qwen/qwen3.8-27b',
    groqTimeoutMs: 5000,
    geminiBaseUrl: 'https://generativelanguage.googleapis.com/v1beta/openai',
    geminiApiKey: 'gemini_dummy_test_key_0000000000000000',
    geminiModel: 'gemini-3.5-flash-lite',
    geminiRequestTimeoutMs: 4000,
    geminiMaxAttempts: 3,
    geminiRetryInitialDelayMs: 200,
    geminiRetryMaxDelayMs: 1000,
    geminiTotalTimeoutMs: 10000,
    ...overrides
  };
}

function makeLoggerSpy() {
  const logs: Array<{ level: 'info' | 'warn' | 'error'; obj: Record<string, unknown>; msg: string }> = [];
  const logger: AiLogger = {
    info: (obj, msg) => logs.push({ level: 'info', obj, msg }),
    warn: (obj, msg) => logs.push({ level: 'warn', obj, msg }),
    error: (obj, msg) => logs.push({ level: 'error', obj, msg })
  };
  return { logger, logs };
}

function jsonResponse(body: unknown, status = 200, headers: Record<string, string> = {}) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json', ...headers }
  });
}

function openAiChatPayload(content: string, model = 'gemini-3.5-flash-lite') {
  return {
    model,
    choices: [{ message: { content } }],
    usage: { completion_tokens: 12, prompt_tokens: 25, total_tokens: 37 }
  };
}

describe('aiClient — reintentos, backoff, fallback y JSON mode (mockeado)', () => {
  it('parseRetryAfterMs parsea segundos, fechas HTTP y rechaza valores inválidos', () => {
    const now = Date.UTC(2026, 11, 5, 12, 0, 0);
    expect(parseRetryAfterMs('2', now)).toBe(2000);
    expect(parseRetryAfterMs('1.5', now)).toBe(1500);
    expect(parseRetryAfterMs('0', now)).toBe(0);
    expect(parseRetryAfterMs('Sat, 05 Dec 2026 12:00:05 GMT', now)).toBe(5000);
    expect(parseRetryAfterMs('Sat, 05 Dec 2026 11:59:50 GMT', now)).toBe(0);
    expect(parseRetryAfterMs('invalido', now)).toBeNull();
    expect(parseRetryAfterMs(null, now)).toBeNull();
  });

  it('computeBackoffDelayMs aplica crecimiento exponencial con jitter y respeta maxDelayMs', () => {
    expect(computeBackoffDelayMs(1, 200, 1000, () => 0.5)).toBe(200);
    expect(computeBackoffDelayMs(2, 200, 1000, () => 0.5)).toBe(400);
    expect(computeBackoffDelayMs(3, 200, 1000, () => 1.0)).toBe(1000);
    expect(computeBackoffDelayMs(4, 200, 1000, () => 0.0)).toBe(750);
  });

  it('usa Groq como primario cuando responde 200 sin llamar a Gemini', async () => {
    const fetchImpl = vi.fn(async (input: RequestInfo | URL) => {
      expect(String(input)).toContain('api.groq.com/openai/v1/chat/completions');
      return jsonResponse(openAiChatPayload('Respuesta de Groq', 'qwen/qwen3.8-27b'));
    }) as unknown as typeof fetch;

    const { logger } = makeLoggerSpy();
    const res = await executeAiChatWithFallback({
      endpoint: 'ai.chat',
      messages: [{ role: 'user', content: 'Hola' }],
      temperature: 0.5,
      maxTokens: 200,
      config: makeTestConfig(),
      logger,
      deps: { fetchImpl }
    });

    expect(res.provider).toBe('groq');
    expect(res.content).toBe('Respuesta de Groq');
    expect(res.model).toBe('qwen/qwen3.8-27b');
    expect(fetchImpl).toHaveBeenCalledTimes(1);
  });

  it('dispara fallback Gemini cuando Groq devuelve 429 usando header Bearer (sin ?key= en URL)', async () => {
    const seenUrls: string[] = [];
    const seenAuthHeaders: Array<string | null> = [];

    const fetchImpl = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
      const url = String(input);
      seenUrls.push(url);
      const headers = new Headers(init?.headers);
      seenAuthHeaders.push(headers.get('authorization'));

      if (url.includes('api.groq.com')) {
        return jsonResponse({ error: 'rate_limit' }, 429);
      }

      const parsedBody = JSON.parse(String(init?.body));
      expect(parsedBody.response_format).toEqual(toneCheckResponseFormat);
      return jsonResponse(
        openAiChatPayload(JSON.stringify({ tone: 'constructive', risk: 'low', suggestion: null }))
      );
    }) as unknown as typeof fetch;

    const { logger } = makeLoggerSpy();
    const res = await executeAiChatWithFallback({
      endpoint: 'ai.tone-check',
      messages: [{ role: 'user', content: 'Gracias por avisar' }],
      temperature: 0.1,
      maxTokens: 150,
      geminiStructuredOutput: {
        responseFormat: toneCheckResponseFormat,
        schema: toneCheckGeminiResponseSchema,
        correctionPrompt: 'Corrige JSON'
      },
      config: makeTestConfig(),
      logger,
      deps: { fetchImpl }
    });

    expect(res.provider).toBe('gemini');
    expect(res.parsed).toEqual({ tone: 'constructive', risk: 'low', suggestion: null });
    expect(seenUrls[1]).toBe('https://generativelanguage.googleapis.com/v1beta/openai/chat/completions');
    expect(seenUrls[1]).not.toContain('key=');
    expect(seenAuthHeaders[1]).toBe('Bearer gemini_dummy_test_key_0000000000000000');
  });

  it('dispara fallback Gemini cuando Groq sufre TimeoutError (brecha 504 resuelta)', async () => {
    const fetchImpl = vi.fn(async (input: RequestInfo | URL) => {
      const url = String(input);
      if (url.includes('api.groq.com')) {
        const timeoutErr = new Error('The operation timed out');
        timeoutErr.name = 'TimeoutError';
        throw timeoutErr;
      }
      return jsonResponse(
        openAiChatPayload(JSON.stringify({ message: 'Propuesta cordial', eventProposal: null }))
      );
    }) as unknown as typeof fetch;

    const { logger, logs } = makeLoggerSpy();
    const res = await executeAiChatWithFallback({
      endpoint: 'ai.chat',
      messages: [{ role: 'user', content: 'Ayuda' }],
      temperature: 0.5,
      maxTokens: 300,
      geminiStructuredOutput: {
        responseFormat: aiChatResponseFormat,
        schema: aiChatGeminiResponseSchema,
        correctionPrompt: 'Corrige JSON'
      },
      config: makeTestConfig(),
      logger,
      deps: { fetchImpl }
    });

    expect(res.provider).toBe('gemini');
    expect(res.parsed?.message).toBe('Propuesta cordial');
    expect(logs.some((l) => l.level === 'warn' && l.obj.timeout === true)).toBe(true);
  });

  it('en 429 de Gemini respeta Retry-After y logra éxito en el reintento sin filtrar llaves en logs', async () => {
    let geminiCalls = 0;
    const sleepCalls: number[] = [];
    let currentTime = 1000;

    const fetchImpl = vi.fn(async (input: RequestInfo | URL) => {
      const url = String(input);
      if (url.includes('api.groq.com')) {
        return jsonResponse({}, 429);
      }
      geminiCalls += 1;
      if (geminiCalls === 1) {
        return jsonResponse({ error: 'rate_limit' }, 429, { 'Retry-After': '1.2' });
      }
      return jsonResponse(
        openAiChatPayload(JSON.stringify({ tone: 'neutral', risk: 'low', suggestion: null }))
      );
    }) as unknown as typeof fetch;

    const { logger, logs } = makeLoggerSpy();
    const config = makeTestConfig({ geminiTotalTimeoutMs: 10000 });
    const res = await executeAiChatWithFallback({
      endpoint: 'ai.tone-check',
      messages: [{ role: 'user', content: 'Contenido privado sensible del usuario' }],
      temperature: 0.1,
      maxTokens: 150,
      geminiStructuredOutput: {
        responseFormat: toneCheckResponseFormat,
        schema: toneCheckGeminiResponseSchema,
        correctionPrompt: 'Corrige'
      },
      config,
      logger,
      deps: {
        fetchImpl,
        sleepImpl: async (ms) => {
          sleepCalls.push(ms);
          currentTime += ms;
        },
        nowImpl: () => currentTime
      }
    });

    expect(geminiCalls).toBe(2);
    expect(sleepCalls).toEqual([1200]);
    expect(res.provider).toBe('gemini');

    const serializedLogs = JSON.stringify(logs);
    expect(serializedLogs).not.toContain('gemini_dummy_test_key');
    expect(serializedLogs).not.toContain('gsk_dummy_groq_test_key');
    expect(serializedLogs).not.toContain('Contenido privado sensible del usuario');
  });

  it('reintenta errores transitorios 503 y de red hasta maxAttempts (3) con backoff exponencial', async () => {
    let geminiCalls = 0;
    const sleepCalls: number[] = [];
    let currentTime = 0;

    const fetchImpl = vi.fn(async (input: RequestInfo | URL) => {
      const url = String(input);
      if (url.includes('api.groq.com')) {
        return jsonResponse({}, 429);
      }
      geminiCalls += 1;
      if (geminiCalls === 1) {
        return jsonResponse({}, 503);
      }
      if (geminiCalls === 2) {
        throw new TypeError('fetch failed');
      }
      return jsonResponse(
        openAiChatPayload(
          JSON.stringify({
            refined_message: 'Hola, propongo cambiar el turno.',
            tone: 'constructive',
            tips: ['Breve y claro']
          })
        )
      );
    }) as unknown as typeof fetch;

    const { logger } = makeLoggerSpy();
    const res = await executeAiChatWithFallback({
      endpoint: 'ai.biff-swap',
      messages: [{ role: 'user', content: 'Cambiar sabado' }],
      temperature: 0.2,
      maxTokens: 300,
      geminiStructuredOutput: {
        responseFormat: biffSwapResponseFormat,
        schema: biffSwapGeminiResponseSchema,
        correctionPrompt: 'Corrige'
      },
      config: makeTestConfig({ geminiRetryInitialDelayMs: 200, geminiRetryMaxDelayMs: 1000 }),
      logger,
      deps: {
        fetchImpl,
        sleepImpl: async (ms) => {
          sleepCalls.push(ms);
          currentTime += ms;
        },
        randomImpl: () => 0.5,
        nowImpl: () => currentTime
      }
    });

    expect(geminiCalls).toBe(3);
    expect(sleepCalls).toEqual([200, 400]);
    expect(res.parsed?.refined_message).toBe('Hola, propongo cambiar el turno.');
  });

  it.each([400, 401, 403])('NO reintenta error HTTP no reintentable %i en Gemini', async (status) => {
    let geminiCalls = 0;
    const sleepImpl = vi.fn(async () => {});

    const fetchImpl = vi.fn(async (input: RequestInfo | URL) => {
      if (String(input).includes('api.groq.com')) {
        return jsonResponse({}, 429);
      }
      geminiCalls += 1;
      return jsonResponse({ error: 'client_error' }, status);
    }) as unknown as typeof fetch;

    const { logger, logs } = makeLoggerSpy();
    await expect(
      executeAiChatWithFallback({
        endpoint: 'ai.chat',
        messages: [{ role: 'user', content: 'Hola' }],
        temperature: 0.5,
        maxTokens: 200,
        config: makeTestConfig(),
        logger,
        deps: { fetchImpl, sleepImpl }
      })
    ).rejects.toMatchObject({
      provider: 'gemini',
      reason: 'non_retryable_http',
      statusCode: status,
      attempts: 1
    });

    expect(geminiCalls).toBe(1);
    expect(sleepImpl).not.toHaveBeenCalled();
    expect(logs.some((l) => l.level === 'error' && l.obj.retryable === false)).toBe(true);
  });

  it('aborta si Retry-After supera el presupuesto total de tiempo sin dormir de más', async () => {
    const sleepImpl = vi.fn(async () => {});
    const fetchImpl = vi.fn(async (input: RequestInfo | URL) => {
      if (String(input).includes('api.groq.com')) {
        return jsonResponse({}, 429);
      }
      return jsonResponse({}, 429, { 'Retry-After': '60' });
    }) as unknown as typeof fetch;

    const { logger } = makeLoggerSpy();
    await expect(
      executeAiChatWithFallback({
        endpoint: 'ai.chat',
        messages: [{ role: 'user', content: 'Hola' }],
        temperature: 0.5,
        maxTokens: 200,
        config: makeTestConfig({ geminiTotalTimeoutMs: 4000 }),
        logger,
        deps: { fetchImpl, sleepImpl, nowImpl: () => 1000 }
      })
    ).rejects.toMatchObject({
      provider: 'gemini',
      reason: 'rate_limit',
      statusCode: 429,
      attempts: 1
    });

    expect(sleepImpl).not.toHaveBeenCalled();
  });

  it('reintenta con prompt de corrección si Gemini devuelve JSON inválido y logra éxito', async () => {
    let geminiCalls = 0;
    const fetchImpl = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
      if (String(input).includes('api.groq.com')) {
        return jsonResponse({}, 429);
      }
      geminiCalls += 1;
      if (geminiCalls === 1) {
        return jsonResponse(openAiChatPayload('{ "tone": "invalido_total" '));
      }
      const sentBody = JSON.parse(String(init?.body));
      expect(sentBody.messages.at(-1).content).toContain('Corrige el JSON');
      return jsonResponse(
        openAiChatPayload(JSON.stringify({ tone: 'tense', risk: 'medium', suggestion: 'Bajar el tono.' }))
      );
    }) as unknown as typeof fetch;

    const { logger } = makeLoggerSpy();
    const res = await executeAiChatWithFallback({
      endpoint: 'ai.tone-check',
      messages: [{ role: 'user', content: 'Nunca cumples' }],
      temperature: 0.1,
      maxTokens: 150,
      geminiStructuredOutput: {
        responseFormat: toneCheckResponseFormat,
        schema: toneCheckGeminiResponseSchema,
        correctionPrompt: 'Corrige el JSON y respeta el esquema.'
      },
      config: makeTestConfig(),
      logger,
      deps: { fetchImpl }
    });

    expect(geminiCalls).toBe(2);
    expect(res.parsed).toEqual({
      tone: 'tense',
      risk: 'medium',
      suggestion: 'Bajar el tono.'
    });
  });

  it('lanza AiProviderError invalid_json si el segundo intento también devuelve JSON roto', async () => {
    const fetchImpl = vi.fn(async (input: RequestInfo | URL) => {
      if (String(input).includes('api.groq.com')) {
        return jsonResponse({}, 429);
      }
      return jsonResponse(openAiChatPayload('texto plano no json'));
    }) as unknown as typeof fetch;

    const { logger } = makeLoggerSpy();
    await expect(
      executeAiChatWithFallback({
        endpoint: 'ai.tone-check',
        messages: [{ role: 'user', content: 'Mensaje' }],
        temperature: 0.1,
        maxTokens: 150,
        geminiStructuredOutput: {
          responseFormat: toneCheckResponseFormat,
          schema: toneCheckGeminiResponseSchema,
          correctionPrompt: 'Corrige JSON'
        },
        config: makeTestConfig(),
        logger,
        deps: { fetchImpl }
      })
    ).rejects.toBeInstanceOf(AiProviderError);
  });
});

describe('Endpoints Fastify /ai/chat, /ai/tone-check y /ai/biff-swap con fallback Gemini', () => {
  let app: FastifyInstance;
  let queries: string[] = [];
  let fetchSpy: ReturnType<typeof vi.spyOn> | null = null;
  let poolQuerySpy: ReturnType<typeof vi.spyOn> | null = null;

  beforeAll(async () => {
    app = (await import('../src/server.js')).app;
    const { pool } = await import('../src/db.js');
    poolQuerySpy = vi.spyOn(pool, 'query').mockImplementation(async (q: unknown) => {
      const text = typeof q === 'string' ? q : (q as { text: string }).text;
      queries.push(text.replace(/\s+/g, ' '));
      const rows = (r: unknown[]) => ({ rows: r, rowCount: r.length }) as any;
      if (text.includes('select auth_version from users')) return rows([{ auth_version: 0 }]);

      if (text.includes('from family_members') && text.includes('select role')) {
        return rows([{ role: 'coParent' }]);
      }
      if (text.includes('from family_members fm') && text.includes('join users u')) {
        return rows([
          { user_id: USER_ID, display_name: 'Padre A', role: 'coParent', fcm_token: null },
          {
            user_id: '33333333-3333-4333-8333-333333333333',
            display_name: 'Madre B',
            role: 'payer',
            fcm_token: null
          }
        ]);
      }
      if (text.includes('from subscriptions') && text.includes('select status')) {
        return rows([
          {
            status: 'active',
            entitlements: ['essential_access', 'ai_access'],
            current_period_ends_at: new Date(Date.now() + 864e5),
            ai_trial_usage: 0,
            ai_monthly_usage: 1,
            ai_usage_period_start: new Date()
          }
        ]);
      }
      if (text.includes('update subscriptions') && text.includes('returning ai_monthly_usage')) {
        return rows([{ ai_monthly_usage: 2, ai_usage_period_start: '2026-12-01' }]);
      }
      return rows([]);
    });
    await app.ready();
  });

  beforeEach(() => {
    queries = [];
  });

  afterEach(() => {
    fetchSpy?.mockRestore();
    fetchSpy = null;
  });

  afterAll(() => {
    poolQuerySpy?.mockRestore();
  });

  const authHeader = () => ({
    authorization: `Bearer ${jwt.sign(
      { id: USER_ID, email: 'test@coparenting.mx', displayName: 'Test' },
      process.env.JWT_SECRET!,
      { audience: 'coparentingmx-mobile', issuer: 'coparentingmx-api', algorithm: 'HS256' }
    )}`
  });

  it('POST /ai/chat: timeout de Groq dispara fallback Gemini y mantiene contrato con eventProposal', async () => {
    fetchSpy = vi.spyOn(globalThis, 'fetch').mockImplementation(async (input) => {
      if (String(input).includes('api.groq.com')) {
        const err = new Error('Timeout');
        err.name = 'TimeoutError';
        throw err;
      }
      return jsonResponse(
        openAiChatPayload(
          JSON.stringify({
            message: 'Perfecto, quedo agendado el evento escolar.',
            eventProposal: {
              title: 'Festival escolar',
              date: '2026-12-12',
              time: '10:00',
              location: 'Auditorio'
            }
          })
        )
      );
    });

    const res = await app.inject({
      method: 'POST',
      url: `/families/${FAMILY_ID}/ai/chat`,
      headers: authHeader(),
      payload: {
        messages: [{ role: 'user', content: 'Sí agenda el festival escolar el 12 de diciembre a las 10:00 en el Auditorio' }]
      }
    });

    expect(res.statusCode).toBe(200);
    const body = res.json();
    expect(body.message).toBe('Perfecto, quedo agendado el evento escolar.');
    expect(body.eventProposal).toEqual({
      title: 'Festival escolar',
      date: '2026-12-12',
      time: '10:00',
      location: 'Auditorio'
    });
    expect(body.model).toBe('gemini-3.5-flash-lite');
    expect(body.aiUsage).toBeDefined();
  });

  it('POST /ai/chat: si Groq da timeout y Gemini falla en todos los intentos, libera cuota y devuelve 503 claro (no 504 crudo)', async () => {
    fetchSpy = vi.spyOn(globalThis, 'fetch').mockImplementation(async (input) => {
      if (String(input).includes('api.groq.com')) {
        const err = new Error('Timeout');
        err.name = 'TimeoutError';
        throw err;
      }
      return jsonResponse({ error: 'unavailable' }, 503);
    });

    const res = await app.inject({
      method: 'POST',
      url: `/families/${FAMILY_ID}/ai/chat`,
      headers: authHeader(),
      payload: {
        messages: [{ role: 'user', content: 'Hola' }]
      }
    });

    expect(res.statusCode).toBe(503);
    const body = res.json();
    expect(body.error).toBe('ai_provider_unavailable');
    expect(body.provider).toBe('gemini');
    expect(body.reason).toBe('transient_http');
    expect(body.message).toContain('disponible');
    expect(queries.some((q) => q.includes('greatest(0, coalesce(ai_monthly_usage'))).toBe(true);
  });

  it('POST /ai/tone-check: Groq 429 cae a Gemini structured output y devuelve {tone, risk, suggestion}', async () => {
    fetchSpy = vi.spyOn(globalThis, 'fetch').mockImplementation(async (input) => {
      if (String(input).includes('api.groq.com')) {
        return jsonResponse({}, 429);
      }
      return jsonResponse(
        openAiChatPayload(
          JSON.stringify({
            tone: 'tense',
            risk: 'medium',
            suggestion: 'Podrías pedir el horario con calma.'
          })
        )
      );
    });

    const res = await app.inject({
      method: 'POST',
      url: `/families/${FAMILY_ID}/ai/tone-check`,
      headers: authHeader(),
      payload: { message: 'Siempre llegas tarde por tu culpa' }
    });

    expect(res.statusCode).toBe(200);
    expect(res.json()).toEqual({
      tone: 'tense',
      risk: 'medium',
      suggestion: 'Podrías pedir el horario con calma.'
    });
  });

  it('POST /ai/tone-check: si Gemini devuelve JSON inválido tras corrección, libera cuota y responde 502 controlado', async () => {
    fetchSpy = vi.spyOn(globalThis, 'fetch').mockImplementation(async (input) => {
      if (String(input).includes('api.groq.com')) {
        return jsonResponse({}, 429);
      }
      return jsonResponse(openAiChatPayload('respuesta invalida no json'));
    });

    const res = await app.inject({
      method: 'POST',
      url: `/families/${FAMILY_ID}/ai/tone-check`,
      headers: authHeader(),
      payload: { message: 'Hola' }
    });

    expect(res.statusCode).toBe(502);
    expect(res.json()).toMatchObject({
      error: 'ai_provider_error',
      provider: 'gemini',
      reason: 'invalid_json'
    });
    expect(queries.some((q) => q.includes('greatest(0, coalesce(ai_monthly_usage'))).toBe(true);
  });

  it('POST /ai/biff-swap: timeout de Groq cae a Gemini structured output y ante fallo total devuelve fallback determinista', async () => {
    fetchSpy = vi.spyOn(globalThis, 'fetch').mockImplementation(async (input) => {
      if (String(input).includes('api.groq.com')) {
        const err = new Error('Timeout');
        err.name = 'TimeoutError';
        throw err;
      }
      return jsonResponse(
        openAiChatPayload(
          JSON.stringify({
            refined_message: 'Hola, te propongo intercambiar el sábado por cita médica.',
            tone: 'constructive',
            tips: ['Mantén el enfoque en los horarios']
          })
        )
      );
    });

    const okRes = await app.inject({
      method: 'POST',
      url: `/families/${FAMILY_ID}/ai/biff-swap`,
      headers: authHeader(),
      payload: { message: 'Tengo cita medica', original_date: '2026-12-12' }
    });

    expect(okRes.statusCode).toBe(200);
    expect(okRes.json()).toEqual({
      refined_message: 'Hola, te propongo intercambiar el sábado por cita médica.',
      tone: 'constructive',
      tips: ['Mantén el enfoque en los horarios']
    });

    fetchSpy = vi.spyOn(globalThis, 'fetch').mockImplementation(async (input) => {
      if (String(input).includes('api.groq.com')) {
        return jsonResponse({}, 429);
      }
      return jsonResponse({}, 403);
    });

    const fallbackRes = await app.inject({
      method: 'POST',
      url: `/families/${FAMILY_ID}/ai/biff-swap`,
      headers: authHeader(),
      payload: { message: 'cita medica', original_date: '2026-12-12' }
    });

    expect(fallbackRes.statusCode).toBe(200);
    expect(fallbackRes.json()).toMatchObject({
      tone: 'constructive',
      tips: ['Mensaje conciso y sin juicios de valor', 'Fechas y motivos claros']
    });
  });
});
