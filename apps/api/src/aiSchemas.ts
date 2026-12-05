import { z } from 'zod';
import type { OpenAiResponseFormat } from './aiClient.js';

/**
 * Esquema Zod y JSON Schema para la respuesta estructurada de `/ai/chat` en Gemini.
 */
export const aiChatGeminiResponseSchema = z.object({
  message: z.string().trim().min(1),
  eventProposal: z
    .object({
      title: z.string().trim().min(1),
      date: z.string().trim().min(1),
      time: z.string().nullable().optional(),
      location: z.string().nullable().optional()
    })
    .nullable()
    .optional()
});

export type AiChatGeminiPayload = z.infer<typeof aiChatGeminiResponseSchema>;

export const aiChatResponseFormat: OpenAiResponseFormat = {
  type: 'json_schema',
  json_schema: {
    name: 'ai_chat_response',
    strict: true,
    schema: {
      type: 'object',
      properties: {
        message: { type: 'string' },
        eventProposal: {
          anyOf: [
            {
              type: 'object',
              properties: {
                title: { type: 'string' },
                date: { type: 'string' },
                time: { anyOf: [{ type: 'string' }, { type: 'null' }] },
                location: { anyOf: [{ type: 'string' }, { type: 'null' }] }
              },
              required: ['title', 'date', 'time', 'location'],
              additionalProperties: false
            },
            { type: 'null' }
          ]
        }
      },
      required: ['message', 'eventProposal'],
      additionalProperties: false
    }
  }
};

/**
 * Esquema Zod y JSON Schema para la respuesta estructurada de `/ai/tone-check` en Gemini.
 */
export const toneCheckGeminiResponseSchema = z.object({
  tone: z.enum(['constructive', 'neutral', 'tense', 'aggressive']),
  risk: z.enum(['low', 'medium', 'high']),
  suggestion: z.string().nullable().optional()
});

export type ToneCheckGeminiPayload = z.infer<typeof toneCheckGeminiResponseSchema>;

export const toneCheckResponseFormat: OpenAiResponseFormat = {
  type: 'json_schema',
  json_schema: {
    name: 'tone_check_response',
    strict: true,
    schema: {
      type: 'object',
      properties: {
        tone: {
          type: 'string',
          enum: ['constructive', 'neutral', 'tense', 'aggressive']
        },
        risk: {
          type: 'string',
          enum: ['low', 'medium', 'high']
        },
        suggestion: {
          anyOf: [{ type: 'string' }, { type: 'null' }]
        }
      },
      required: ['tone', 'risk', 'suggestion'],
      additionalProperties: false
    }
  }
};

/**
 * Esquema Zod y JSON Schema para la respuesta estructurada de `/ai/biff-swap` en Gemini.
 */
export const biffSwapGeminiResponseSchema = z.object({
  refined_message: z.string().trim().min(1),
  tone: z.string().trim().min(1),
  tips: z.array(z.string().trim().min(1))
});

export type BiffSwapGeminiPayload = z.infer<typeof biffSwapGeminiResponseSchema>;

export const biffSwapResponseFormat: OpenAiResponseFormat = {
  type: 'json_schema',
  json_schema: {
    name: 'biff_swap_response',
    strict: true,
    schema: {
      type: 'object',
      properties: {
        refined_message: { type: 'string' },
        tone: { type: 'string' },
        tips: {
          type: 'array',
          items: { type: 'string' }
        }
      },
      required: ['refined_message', 'tone', 'tips'],
      additionalProperties: false
    }
  }
};
