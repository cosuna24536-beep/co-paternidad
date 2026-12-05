import type { z } from 'zod';

export type AiEndpointName = 'ai.chat' | 'ai.tone-check' | 'ai.biff-swap';
export type AiProviderName = 'groq' | 'gemini';

export type ChatMessage = {
  role: 'system' | 'user' | 'assistant';
  content: string;
};

export type OpenAiResponseFormat =
  | { type: 'json_object' }
  | {
      type: 'json_schema';
      json_schema: {
        name: string;
        strict?: boolean;
        schema: Record<string, unknown>;
      };
    };

export interface AiLogger {
  info(obj: Record<string, unknown>, msg: string): void;
  warn(obj: Record<string, unknown>, msg: string): void;
  error(obj: Record<string, unknown>, msg: string): void;
}

export type AiFailureReason =
  | 'timeout'
  | 'rate_limit'
  | 'network_error'
  | 'transient_http'
  | 'non_retryable_http'
  | 'empty_response'
  | 'invalid_json'
  | 'budget_exhausted'
  | 'not_configured';

/**
 * Error controlado del cliente de IA con contexto de proveedor, motivo e intentos.
 */
export class AiProviderError extends Error {
  readonly provider: AiProviderName;
  readonly reason: AiFailureReason;
  readonly statusCode?: number;
  readonly attempts: number;
  readonly groqFailureReason?: string;

  constructor(params: {
    message: string;
    provider: AiProviderName;
    reason: AiFailureReason;
    statusCode?: number;
    attempts: number;
    groqFailureReason?: string;
  }) {
    super(params.message);
    this.name = 'AiProviderError';
    this.provider = params.provider;
    this.reason = params.reason;
    this.statusCode = params.statusCode;
    this.attempts = params.attempts;
    this.groqFailureReason = params.groqFailureReason;
  }
}

export interface AiRuntimeDeps {
  fetchImpl?: typeof fetch;
  sleepImpl?: (ms: number) => Promise<void>;
  randomImpl?: () => number;
  nowImpl?: () => number;
}

export interface AiProviderConfig {
  groqBaseUrl: string;
  groqApiKey?: string;
  groqModel: string;
  groqTimeoutMs: number;
  geminiBaseUrl: string;
  geminiApiKey?: string;
  geminiModel: string;
  geminiRequestTimeoutMs: number;
  geminiMaxAttempts: number;
  geminiRetryInitialDelayMs: number;
  geminiRetryMaxDelayMs: number;
  geminiTotalTimeoutMs: number;
}

export interface ChatCompletionUsage {
  completion_tokens?: number;
  prompt_tokens?: number;
  total_tokens?: number;
}

export interface OpenAiCompatibleChatParams {
  baseUrl: string;
  apiKey: string;
  model: string;
  messages: ChatMessage[];
  temperature: number;
  maxTokens: number;
  timeoutMs: number;
  responseFormat?: OpenAiResponseFormat;
  fetchImpl?: typeof fetch;
}

export interface OpenAiCompatibleChatResult {
  ok: boolean;
  status: number;
  retryAfterHeader: string | null;
  content: string;
  model: string;
  usage?: ChatCompletionUsage;
}

export interface GeminiStructuredOutputConfig<T> {
  responseFormat: OpenAiResponseFormat;
  schema: z.ZodType<T>;
  correctionPrompt: string;
}

export interface ExecuteAiChatParams<T = unknown> {
  endpoint: AiEndpointName;
  messages: ChatMessage[];
  geminiMessages?: ChatMessage[];
  temperature: number;
  maxTokens: number;
  geminiStructuredOutput?: GeminiStructuredOutputConfig<T>;
  config: AiProviderConfig;
  logger: AiLogger;
  deps?: AiRuntimeDeps;
}

export interface ExecuteAiChatResult<T = unknown> {
  provider: AiProviderName;
  content: string;
  parsed?: T;
  model: string;
  usage?: ChatCompletionUsage;
}

// Códigos HTTP transitorios recomendados en el cookbook oficial de Gemini (Error_handling.ipynb).
export const RETRYABLE_HTTP_STATUS_CODES = new Set([408, 429, 500, 502, 503, 504]);

const MIN_REMAINING_BUDGET_MS = 500;
const MIN_CORRECTION_BUDGET_MS = 1500;

/**
 * Indica si el código HTTP corresponde a un error transitorio reintentable.
 */
export function isRetryableHttpStatus(status: number): boolean {
  return RETRYABLE_HTTP_STATUS_CODES.has(status);
}

/**
 * Indica si el código HTTP corresponde a un error de cliente no reintentable (400, 401, 403, etc.).
 */
export function isNonRetryableHttpStatus(status: number): boolean {
  return status >= 400 && status < 500 && status !== 408 && status !== 429;
}

/**
 * Detecta errores de timeout producidos por AbortSignal.timeout o cancelación.
 */
export function isTimeoutError(error: unknown): boolean {
  return (
    error instanceof Error &&
    (error.name === 'TimeoutError' || error.name === 'AbortError')
  );
}

/**
 * Parsea el encabezado Retry-After (en segundos o fecha HTTP) a milisegundos.
 */
export function parseRetryAfterMs(
  headerValue: string | null | undefined,
  nowMs: number = Date.now()
): number | null {
  if (!headerValue) {
    return null;
  }

  const trimmed = headerValue.trim();
  if (!trimmed) {
    return null;
  }

  const numericSeconds = Number(trimmed);
  if (Number.isFinite(numericSeconds) && !Number.isNaN(numericSeconds)) {
    return numericSeconds >= 0 ? Math.ceil(numericSeconds * 1000) : null;
  }

  const parsedDateMs = Date.parse(trimmed);
  if (!Number.isNaN(parsedDateMs)) {
    return Math.max(0, parsedDateMs - nowMs);
  }

  return null;
}

/**
 * Calcula el backoff exponencial con jitter suave acotado por maxDelayMs.
 */
export function computeBackoffDelayMs(
  attempt: number,
  initialDelayMs: number,
  maxDelayMs: number,
  randomImpl: () => number = Math.random
): number {
  const safeAttempt = Math.max(1, attempt);
  const exponentialBase = initialDelayMs * 2 ** (safeAttempt - 1);
  const capped = Math.min(maxDelayMs, exponentialBase);
  const jitterFactor = 0.75 + randomImpl() * 0.5;
  return Math.max(0, Math.min(maxDelayMs, Math.round(capped * jitterFactor)));
}

/**
 * Normaliza el campo content de respuestas OpenAI-compatible (string o bloques de texto).
 */
export function normalizeAssistantContent(
  content: string | Array<{ text?: string; type?: string }> | undefined
): string {
  if (typeof content === 'string') {
    return content.trim();
  }

  if (Array.isArray(content)) {
    return content
      .map((item) => item?.text?.trim() ?? '')
      .filter(Boolean)
      .join('\n')
      .trim();
  }

  return '';
}

/**
 * Limpia delimitadores markdown ```json ... ``` en caso de que el modelo los incluya.
 */
export function stripMarkdownJsonFences(raw: string): string {
  return raw.replace(/```json\s*|\s*```/gi, '').trim();
}

const defaultSleep = (ms: number) =>
  new Promise<void>((resolve) => setTimeout(resolve, ms));

/**
 * Cliente HTTP OpenAI-compatible compartido para Groq y Gemini (/chat/completions).
 * Envía siempre la credencial por header Authorization: Bearer, nunca en la URL.
 */
export async function callOpenAiCompatibleChat(
  params: OpenAiCompatibleChatParams
): Promise<OpenAiCompatibleChatResult> {
  const fetchFn = params.fetchImpl ?? fetch;
  const endpointUrl = `${params.baseUrl.replace(/\/+$/, '')}/chat/completions`;

  const requestBody: Record<string, unknown> = {
    model: params.model,
    messages: params.messages,
    temperature: params.temperature,
    max_tokens: params.maxTokens
  };

  if (params.responseFormat) {
    requestBody.response_format = params.responseFormat;
  }

  const response = await fetchFn(endpointUrl, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${params.apiKey}`,
      'Content-Type': 'application/json',
      Accept: 'application/json'
    },
    body: JSON.stringify(requestBody),
    signal: AbortSignal.timeout(params.timeoutMs)
  });

  const retryAfterHeader = response.headers.get('retry-after');

  if (!response.ok) {
    // Drenar o descartar el cuerpo sin propagar contenido sensible al exterior.
    await response.body?.cancel().catch(() => {});
    return {
      ok: false,
      status: response.status,
      retryAfterHeader,
      content: '',
      model: params.model
    };
  }

  const body = (await response.json()) as {
    choices?: Array<{
      message?: {
        content?: string | Array<{ text?: string; type?: string }>;
      };
    }>;
    model?: string;
    usage?: ChatCompletionUsage;
  };

  return {
    ok: true,
    status: response.status,
    retryAfterHeader,
    content: normalizeAssistantContent(body.choices?.[0]?.message?.content),
    model: body.model ?? params.model,
    usage: body.usage
  };
}

/**
 * Ejecuta llamadas al fallback Gemini con reintentos limitados, backoff exponencial
 * con jitter, respeto a Retry-After y límite estricto de presupuesto total de tiempo.
 */
export async function callGeminiWithRetry(params: {
  endpoint: AiEndpointName;
  messages: ChatMessage[];
  temperature: number;
  maxTokens: number;
  responseFormat?: OpenAiResponseFormat;
  config: AiProviderConfig;
  logger: AiLogger;
  deps?: AiRuntimeDeps;
  deadlineMs?: number;
  maxAttemptsOverride?: number;
  groqFailureReason?: string;
}): Promise<{
  content: string;
  model: string;
  usage?: ChatCompletionUsage;
  attempts: number;
}> {
  const apiKey = params.config.geminiApiKey;
  if (!apiKey) {
    throw new AiProviderError({
      message: 'Gemini fallback API key is not configured',
      provider: 'gemini',
      reason: 'not_configured',
      attempts: 0,
      groqFailureReason: params.groqFailureReason
    });
  }

  const now = params.deps?.nowImpl ?? Date.now;
  const sleep = params.deps?.sleepImpl ?? defaultSleep;
  const random = params.deps?.randomImpl ?? Math.random;
  const maxAttempts = params.maxAttemptsOverride ?? params.config.geminiMaxAttempts;
  const deadlineMs = params.deadlineMs ?? now() + params.config.geminiTotalTimeoutMs;

  let lastReason: AiFailureReason = 'transient_http';
  let lastStatusCode: number | undefined;

  for (let attempt = 1; attempt <= maxAttempts; attempt++) {
    const remainingMs = deadlineMs - now();
    if (remainingMs < MIN_REMAINING_BUDGET_MS) {
      params.logger.warn(
        {
          provider: 'gemini',
          endpoint: params.endpoint,
          attempt,
          maxAttempts,
          remainingMs
        },
        'Presupuesto de tiempo agotado antes de intentar fallback Gemini'
      );
      throw new AiProviderError({
        message: 'Gemini retry time budget exhausted',
        provider: 'gemini',
        reason: 'budget_exhausted',
        statusCode: lastStatusCode,
        attempts: attempt - 1,
        groqFailureReason: params.groqFailureReason
      });
    }

    const attemptTimeoutMs = Math.min(params.config.geminiRequestTimeoutMs, remainingMs);
    const attemptStartMs = now();

    params.logger.info(
      {
        provider: 'gemini',
        endpoint: params.endpoint,
        attempt,
        maxAttempts,
        model: params.config.geminiModel,
        timeoutMs: attemptTimeoutMs,
        structuredOutput: Boolean(params.responseFormat)
      },
      'Ejecutando intento de fallback Gemini'
    );

    try {
      const result = await callOpenAiCompatibleChat({
        baseUrl: params.config.geminiBaseUrl,
        apiKey,
        model: params.config.geminiModel,
        messages: params.messages,
        temperature: params.temperature,
        maxTokens: params.maxTokens,
        timeoutMs: attemptTimeoutMs,
        responseFormat: params.responseFormat,
        fetchImpl: params.deps?.fetchImpl
      });

      const elapsedMs = now() - attemptStartMs;

      if (result.ok) {
        if (!result.content) {
          lastReason = 'empty_response';
          params.logger.warn(
            {
              provider: 'gemini',
              endpoint: params.endpoint,
              attempt,
              maxAttempts,
              statusCode: result.status,
              elapsedMs
            },
            'Gemini devolvió respuesta vacía'
          );

          if (attempt === maxAttempts) {
            throw new AiProviderError({
              message: 'Gemini returned an empty response',
              provider: 'gemini',
              reason: 'empty_response',
              statusCode: result.status,
              attempts: attempt,
              groqFailureReason: params.groqFailureReason
            });
          }

          const delayMs = computeBackoffDelayMs(
            attempt,
            params.config.geminiRetryInitialDelayMs,
            params.config.geminiRetryMaxDelayMs,
            random
          );
          if (delayMs >= deadlineMs - now() - MIN_REMAINING_BUDGET_MS) {
            throw new AiProviderError({
              message: 'Gemini returned an empty response and retry budget is exhausted',
              provider: 'gemini',
              reason: 'empty_response',
              statusCode: result.status,
              attempts: attempt,
              groqFailureReason: params.groqFailureReason
            });
          }
          await sleep(delayMs);
          continue;
        }

        params.logger.info(
          {
            provider: 'gemini',
            endpoint: params.endpoint,
            attempt,
            statusCode: result.status,
            elapsedMs
          },
          'Intento de fallback Gemini completado con éxito'
        );

        return {
          content: result.content,
          model: result.model,
          usage: result.usage,
          attempts: attempt
        };
      }

      lastStatusCode = result.status;

      // Errores 4xx no transitorios (400, 401, 403, etc.): nunca reintentar.
      if (isNonRetryableHttpStatus(result.status)) {
        params.logger.error(
          {
            provider: 'gemini',
            endpoint: params.endpoint,
            attempt,
            statusCode: result.status,
            elapsedMs,
            retryable: false
          },
          'Gemini devolvió error HTTP no reintentable'
        );
        throw new AiProviderError({
          message: `Gemini non-retryable HTTP error (${result.status})`,
          provider: 'gemini',
          reason: 'non_retryable_http',
          statusCode: result.status,
          attempts: attempt,
          groqFailureReason: params.groqFailureReason
        });
      }

      if (isRetryableHttpStatus(result.status)) {
        lastReason = result.status === 429 ? 'rate_limit' : 'transient_http';
        const retryAfterMs =
          result.status === 429 || result.status === 503
            ? parseRetryAfterMs(result.retryAfterHeader, now())
            : null;

        if (attempt === maxAttempts) {
          params.logger.warn(
            {
              provider: 'gemini',
              endpoint: params.endpoint,
              attempt,
              maxAttempts,
              statusCode: result.status,
              elapsedMs
            },
            'Gemini agotó reintentos tras error HTTP transitorio'
          );
          throw new AiProviderError({
            message: `Gemini exhausted retries after HTTP ${result.status}`,
            provider: 'gemini',
            reason: lastReason,
            statusCode: result.status,
            attempts: attempt,
            groqFailureReason: params.groqFailureReason
          });
        }

        const backoffDelayMs = computeBackoffDelayMs(
          attempt,
          params.config.geminiRetryInitialDelayMs,
          params.config.geminiRetryMaxDelayMs,
          random
        );
        const delayMs = retryAfterMs !== null ? retryAfterMs : backoffDelayMs;
        const leftAfterWait = deadlineMs - now() - delayMs;

        if (leftAfterWait < MIN_REMAINING_BUDGET_MS) {
          params.logger.warn(
            {
              provider: 'gemini',
              endpoint: params.endpoint,
              attempt,
              statusCode: result.status,
              delayMs,
              retryAfterMs,
              remainingMs: deadlineMs - now()
            },
            'Espera de reintento Gemini excede presupuesto total; abortando'
          );
          throw new AiProviderError({
            message: `Gemini retry delay exceeds total budget after HTTP ${result.status}`,
            provider: 'gemini',
            reason: result.status === 429 ? 'rate_limit' : 'budget_exhausted',
            statusCode: result.status,
            attempts: attempt,
            groqFailureReason: params.groqFailureReason
          });
        }

        params.logger.warn(
          {
            provider: 'gemini',
            endpoint: params.endpoint,
            attempt,
            maxAttempts,
            statusCode: result.status,
            delayMs,
            retryAfterMs,
            elapsedMs
          },
          'Error transitorio en Gemini; esperando backoff antes de reintentar'
        );

        await sleep(delayMs);
        continue;
      }

      // Otros códigos no esperados tampoco se reintentan.
      params.logger.error(
        {
          provider: 'gemini',
          endpoint: params.endpoint,
          attempt,
          statusCode: result.status,
          elapsedMs
        },
        'Gemini devolvió código HTTP inesperado sin reintento'
      );
      throw new AiProviderError({
        message: `Gemini unexpected HTTP error (${result.status})`,
        provider: 'gemini',
        reason: 'non_retryable_http',
        statusCode: result.status,
        attempts: attempt,
        groqFailureReason: params.groqFailureReason
      });
    } catch (error) {
      if (error instanceof AiProviderError) {
        throw error;
      }

      const elapsedMs = now() - attemptStartMs;
      const timeout = isTimeoutError(error);
      lastReason = timeout ? 'timeout' : 'network_error';
      const errorName = error instanceof Error ? error.name : 'UnknownError';

      if (attempt === maxAttempts) {
        params.logger.warn(
          {
            provider: 'gemini',
            endpoint: params.endpoint,
            attempt,
            maxAttempts,
            errorName,
            timeout,
            elapsedMs
          },
          'Gemini agotó reintentos por timeout o error de red'
        );
        throw new AiProviderError({
          message: `Gemini ${lastReason} after ${attempt} attempts`,
          provider: 'gemini',
          reason: lastReason,
          attempts: attempt,
          groqFailureReason: params.groqFailureReason
        });
      }

      const delayMs = computeBackoffDelayMs(
        attempt,
        params.config.geminiRetryInitialDelayMs,
        params.config.geminiRetryMaxDelayMs,
        random
      );

      if (deadlineMs - now() - delayMs < MIN_REMAINING_BUDGET_MS) {
        params.logger.warn(
          {
            provider: 'gemini',
            endpoint: params.endpoint,
            attempt,
            errorName,
            delayMs,
            remainingMs: deadlineMs - now()
          },
          'Presupuesto de tiempo insuficiente para reintentar Gemini tras error de red/timeout'
        );
        throw new AiProviderError({
          message: `Gemini ${lastReason} and retry budget exhausted`,
          provider: 'gemini',
          reason: lastReason,
          attempts: attempt,
          groqFailureReason: params.groqFailureReason
        });
      }

      params.logger.warn(
        {
          provider: 'gemini',
          endpoint: params.endpoint,
          attempt,
          maxAttempts,
          errorName,
          timeout,
          delayMs,
          elapsedMs
        },
        'Timeout o error de red en Gemini; reintentando con backoff'
      );

      await sleep(delayMs);
    }
  }

  throw new AiProviderError({
    message: 'Gemini exhausted all retry attempts',
    provider: 'gemini',
    reason: lastReason,
    statusCode: lastStatusCode,
    attempts: maxAttempts,
    groqFailureReason: params.groqFailureReason
  });
}

function parseAndValidateStructuredOutput<T>(
  rawContent: string,
  schema: z.ZodType<T>
): { ok: true; data: T } | { ok: false; issueSummary: string } {
  const cleaned = stripMarkdownJsonFences(rawContent);
  let jsonValue: unknown;
  try {
    jsonValue = JSON.parse(cleaned);
  } catch {
    return {
      ok: false,
      issueSummary: 'invalid_json_syntax'
    };
  }

  const parsed = schema.safeParse(jsonValue);
  if (!parsed.success) {
    return {
      ok: false,
      issueSummary: parsed.error.issues
        .map((issue) => `${issue.path.join('.') || 'root'}: ${issue.code}`)
        .slice(0, 4)
        .join('; ')
    };
  }

  return { ok: true, data: parsed.data };
}

/**
 * Orquesta Groq como proveedor primario y Gemini como respaldo automático ante 429,
 * timeout (HTTP 408/504 o TimeoutError) o error de red/ausencia de llave Groq.
 */
export async function executeAiChatWithFallback<T = unknown>(
  params: ExecuteAiChatParams<T>
): Promise<ExecuteAiChatResult<T>> {
  const { config, logger, deps } = params;
  const now = deps?.nowImpl ?? Date.now;

  if (!config.groqApiKey && !config.geminiApiKey) {
    throw new AiProviderError({
      message: 'No AI provider configured',
      provider: 'groq',
      reason: 'not_configured',
      attempts: 0
    });
  }

  let groqFailureReason: string | undefined;

  // 1. Proveedor primario: Groq
  if (config.groqApiKey) {
    try {
      const groqRes = await callOpenAiCompatibleChat({
        baseUrl: config.groqBaseUrl,
        apiKey: config.groqApiKey,
        model: config.groqModel,
        messages: params.messages,
        temperature: params.temperature,
        maxTokens: params.maxTokens,
        timeoutMs: config.groqTimeoutMs,
        fetchImpl: deps?.fetchImpl
      });

      if (groqRes.ok) {
        if (!groqRes.content) {
          throw new AiProviderError({
            message: 'Groq returned an empty response',
            provider: 'groq',
            reason: 'empty_response',
            statusCode: groqRes.status,
            attempts: 1
          });
        }

        return {
          provider: 'groq',
          content: groqRes.content,
          model: groqRes.model,
          usage: groqRes.usage
        };
      }

      if (groqRes.status === 429) {
        groqFailureReason = 'rate_limit_429';
        logger.warn(
          { provider: 'groq', endpoint: params.endpoint, statusCode: 429 },
          'Groq devolvió 429 (rate limit); activando fallback Gemini'
        );
      } else if (groqRes.status === 408 || groqRes.status === 504) {
        groqFailureReason = `http_timeout_${groqRes.status}`;
        logger.warn(
          { provider: 'groq', endpoint: params.endpoint, statusCode: groqRes.status },
          'Groq devolvió timeout HTTP; activando fallback Gemini'
        );
      } else {
        logger.error(
          { provider: 'groq', endpoint: params.endpoint, statusCode: groqRes.status },
          'Groq devolvió error HTTP sin fallback'
        );
        throw new AiProviderError({
          message: `Groq HTTP error (${groqRes.status})`,
          provider: 'groq',
          reason: isNonRetryableHttpStatus(groqRes.status)
            ? 'non_retryable_http'
            : 'transient_http',
          statusCode: groqRes.status,
          attempts: 1
        });
      }
    } catch (error) {
      if (error instanceof AiProviderError) {
        throw error;
      }

      const timeout = isTimeoutError(error);
      groqFailureReason = timeout ? 'timeout' : 'network_error';
      const errorName = error instanceof Error ? error.name : 'UnknownError';
      logger.warn(
        {
          provider: 'groq',
          endpoint: params.endpoint,
          errorName,
          timeout
        },
        'Groq no disponible o agotó timeout; activando fallback Gemini'
      );
    }
  }

  // Si Groq falló por 429/timeout/red y no existe llave Gemini, devolver error controlado.
  if (!config.geminiApiKey) {
    throw new AiProviderError({
      message: `Groq failed (${groqFailureReason ?? 'unavailable'}) and Gemini fallback is not configured`,
      provider: 'groq',
      reason: groqFailureReason === 'rate_limit_429' ? 'rate_limit' : 'timeout',
      attempts: 1,
      groqFailureReason
    });
  }

  // 2. Proveedor de respaldo: Gemini con reintentos, backoff y JSON mode / structured output
  const deadlineMs = now() + config.geminiTotalTimeoutMs;
  const geminiMessages = params.geminiMessages ?? params.messages;
  const structured = params.geminiStructuredOutput;

  const geminiRes = await callGeminiWithRetry({
    endpoint: params.endpoint,
    messages: geminiMessages,
    temperature: params.temperature,
    maxTokens: params.maxTokens,
    responseFormat: structured?.responseFormat,
    config,
    logger,
    deps,
    deadlineMs,
    groqFailureReason
  });

  if (!structured) {
    return {
      provider: 'gemini',
      content: geminiRes.content,
      model: geminiRes.model,
      usage: geminiRes.usage
    };
  }

  const firstValidation = parseAndValidateStructuredOutput(
    geminiRes.content,
    structured.schema
  );
  if (firstValidation.ok) {
    return {
      provider: 'gemini',
      content: geminiRes.content,
      parsed: firstValidation.data,
      model: geminiRes.model,
      usage: geminiRes.usage
    };
  }

  logger.warn(
    {
      provider: 'gemini',
      endpoint: params.endpoint,
      validationIssue: firstValidation.issueSummary
    },
    'Gemini devolvió JSON inválido o fuera de esquema; intentando corrección'
  );

  // Patrón de corrección controlada cuando el presupuesto restante lo permite.
  if (deadlineMs - now() < MIN_CORRECTION_BUDGET_MS) {
    throw new AiProviderError({
      message: 'Gemini returned invalid JSON and no time budget remained for correction',
      provider: 'gemini',
      reason: 'invalid_json',
      attempts: geminiRes.attempts,
      groqFailureReason
    });
  }

  const correctionMessages: ChatMessage[] = [
    ...geminiMessages,
    { role: 'assistant', content: geminiRes.content.slice(0, 1000) },
    { role: 'user', content: structured.correctionPrompt }
  ];

  const correctedRes = await callGeminiWithRetry({
    endpoint: params.endpoint,
    messages: correctionMessages,
    temperature: 0.1,
    maxTokens: params.maxTokens,
    responseFormat: structured.responseFormat,
    config,
    logger,
    deps,
    deadlineMs,
    maxAttemptsOverride: 1,
    groqFailureReason
  });

  const secondValidation = parseAndValidateStructuredOutput(
    correctedRes.content,
    structured.schema
  );
  if (secondValidation.ok) {
    return {
      provider: 'gemini',
      content: correctedRes.content,
      parsed: secondValidation.data,
      model: correctedRes.model,
      usage: correctedRes.usage
    };
  }

  logger.error(
    {
      provider: 'gemini',
      endpoint: params.endpoint,
      validationIssue: secondValidation.issueSummary
    },
    'Gemini devolvió JSON inválido tras intento de corrección'
  );

  throw new AiProviderError({
    message: 'Gemini returned invalid structured output after correction attempt',
    provider: 'gemini',
    reason: 'invalid_json',
    attempts: geminiRes.attempts + correctedRes.attempts,
    groqFailureReason
  });
}

/**
 * Traduce AiProviderError a un status HTTP y payload estructurado sin exponer secretos.
 */
export function mapAiErrorToHttpResponse(error: AiProviderError): {
  statusCode: 502 | 503;
  body: {
    error: string;
    message: string;
    provider: AiProviderName;
    reason: AiFailureReason;
  };
} {
  switch (error.reason) {
    case 'timeout':
    case 'budget_exhausted':
      return {
        statusCode: 503,
        body: {
          error: 'ai_provider_timeout',
          message:
            'El asistente de IA tardó demasiado en responder en el proveedor principal y de respaldo. Intenta nuevamente en unos segundos.',
          provider: error.provider,
          reason: error.reason
        }
      };
    case 'rate_limit':
      return {
        statusCode: 503,
        body: {
          error: 'ai_rate_limited',
          message:
            'El servicio de IA está saturado temporalmente. Por favor espera unos segundos e intenta de nuevo.',
          provider: error.provider,
          reason: error.reason
        }
      };
    case 'network_error':
    case 'transient_http':
      return {
        statusCode: 503,
        body: {
          error: 'ai_provider_unavailable',
          message:
            'El servicio de IA no está disponible temporalmente. Intenta de nuevo en unos momentos.',
          provider: error.provider,
          reason: error.reason
        }
      };
    case 'invalid_json':
    case 'empty_response':
    case 'non_retryable_http':
    case 'not_configured':
    default:
      return {
        statusCode: 502,
        body: {
          error: 'ai_provider_error',
          message:
            'No fue posible obtener una respuesta válida del asistente de IA en este momento.',
          provider: error.provider,
          reason: error.reason
        }
      };
  }
}
