import { resolveSwapExpiry } from './swapExpiry.js';
import { calcTurno } from './custodyLogic.js';
import { runShiftNotices } from './shiftNotifier.js';
import { createHash, randomBytes, randomUUID, timingSafeEqual } from 'node:crypto';
import { createReadStream, existsSync } from 'node:fs';
import { mkdir, unlink, writeFile } from 'node:fs/promises';
import { basename, join, normalize } from 'node:path';

import cors from '@fastify/cors';
import helmet from '@fastify/helmet';
import multipart from '@fastify/multipart';
import rateLimit from '@fastify/rate-limit';
import sensible from '@fastify/sensible';
import fastify, { type FastifyRequest } from 'fastify';
import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { z } from 'zod';
import { GoogleAuth, OAuth2Client } from 'google-auth-library';

import { env } from './config.js';
import {
  AiProviderError,
  type AiProviderConfig,
  executeAiChatWithFallback,
  mapAiErrorToHttpResponse,
  stripMarkdownJsonFences
} from './aiClient.js';
import {
  aiChatGeminiResponseSchema,
  aiChatResponseFormat,
  biffSwapGeminiResponseSchema,
  biffSwapResponseFormat,
  toneCheckGeminiResponseSchema,
  toneCheckResponseFormat
} from './aiSchemas.js';
import { enterSystemContext, pool, runAsSystem, setDbUserContext, withTransaction } from './db.js';
import { sendEmail } from './mailer.js';
import {
  deriveInviteStatus, inviteRef, inviteRefSchema, maskInviteCode,
  normalizeHandover, pinnedBodySchema, validateHandover
} from './familyExtras.js';
import {
  buildPasswordResetEmail,
  generateResetToken,
  hashResetToken,
  isResetTokenUsable,
  PASSWORD_RESET_GENERIC_RESPONSE,
  resetTokenExpiry
} from './passwordReset.js';
import type { AuthUser, FamilyRole } from './types.js';

declare module 'fastify' {
  interface FastifyRequest {
    user?: AuthUser;
  }
}

const googleClient = new OAuth2Client();
const fcmAuth = new GoogleAuth({
  scopes: ['https://www.googleapis.com/auth/firebase.messaging'],
  keyFilename: env.GOOGLE_APPLICATION_CREDENTIALS || (existsSync('/app/service-account.json') ? '/app/service-account.json' : undefined)
});

async function getFcmAccessToken(): Promise<string | null> {
  try {
    const client = await fcmAuth.getClient();
    const tokenResponse = await client.getAccessToken();
    return tokenResponse.token ?? null;
  } catch {
    return null;
  }
}

const managerRoles: FamilyRole[] = ['payer', 'coParent', 'guardian'];
const assignableRoles: FamilyRole[] = ['coParent', 'guardian', 'viewer'];
const allowedFolders = ['receipts', 'diary', 'docs'] as const;
const allowedAgreementTypes = ['schedule_change', 'expense_review', 'document_request'] as const;
const allowedAgreementResponses = ['accepted', 'countered', 'declined'] as const;
const allowedAdultAvatarIds = ['adult_a', 'adult_b', 'adult_neutral', 'initials'] as const;
const maxUploadBytes = 10 * 1024 * 1024;
const maxAvatarUploadBytes = 5 * 1024 * 1024;

const app = fastify({
  logger: {
    level: env.NODE_ENV === 'production' ? 'info' : 'debug',
    redact: [
      'req.headers.authorization',
      'req.headers.cookie',
      'req.body.password',
      'req.body.currentPassword',
      'req.body.newPassword',
      'req.body.idToken',
      'req.body.token'
    ]
  }
});

await app.register(helmet, {
  contentSecurityPolicy: {
    directives: {
      defaultSrc: ["'self'"],
      styleSrc: ["'self'", "'unsafe-inline'"],
      scriptSrc: ["'self'"],
      imgSrc: ["'self'", 'data:', 'https:']
    }
  },
  crossOriginResourcePolicy: { policy: 'cross-origin' },
  referrerPolicy: { policy: 'strict-origin-when-cross-origin' }
});
await app.register(cors, {
  origin: env.NODE_ENV === 'production' ? [env.PUBLIC_WEB_BASE_URL] : true
});
await app.register(rateLimit, {
  max: 120,
  timeWindow: '1 minute'
});
await app.register(sensible);
app.addContentTypeParser(
  'application/x-www-form-urlencoded',
  { parseAs: 'string' },
  (_request, body, done) => {
    try {
      done(null, Object.fromEntries(new URLSearchParams(body as string)));
    } catch (error) {
      done(error as Error, undefined);
    }
  }
);
await app.register(multipart, {
  limits: {
    fileSize: maxUploadBytes,
    files: 1
  }
});

app.get('/health', async () => {
  const result = await pool.query('select now() as now');

  return {
    ok: true,
    database: Boolean(result.rows[0]?.now)
  };
});

app.get('/app/version', async () => {
  return {
    android: {
      min_version: env.APP_ANDROID_MIN_VERSION,
      store_url: 'https://play.google.com/store/apps/details?id=com.coparentingmx.app',
    }
  };
});

const legalHtmlLayout = (title: string, content: string) => `<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8"/>
  <meta name="viewport" content="width=device-width, initial-scale=1.0"/>
  <title>${title} — CoParenting MX</title>
  <style>
    *{box-sizing:border-box;margin:0;padding:0}
    body{font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,sans-serif;background:#f8f9ff;color:#0b1c30;min-height:100vh;display:flex;align-items:center;justify-content:center;padding:24px}
    .card{background:#fff;border-radius:16px;padding:36px 32px;max-width:680px;width:100%;box-shadow:0 2px 16px rgba(0,0,0,.08);max-height:90vh;overflow-y:auto}
    .logo{font-size:22px;font-weight:800;color:#0058be;margin-bottom:20px}
    h1{font-size:22px;font-weight:700;margin-bottom:14px;color:#0b1c30}
    h2{font-size:16px;font-weight:600;margin-top:20px;margin-bottom:8px;color:#0058be}
    p{font-size:14px;line-height:1.6;color:#424754;margin-bottom:12px}
    ul,ol{padding-left:20px;color:#424754;font-size:14px;line-height:1.8;margin-bottom:12px}
    .warn{background:#fff3cd;border:1px solid #ffc107;border-radius:8px;padding:12px 16px;font-size:13px;color:#856404;margin-top:20px}
    a{color:#0058be;text-decoration:none}
    a:hover{text-decoration:underline}
    .badge{display:inline-block;padding:4px 8px;border-radius:6px;background:#e8f0fe;color:#0058be;font-size:12px;font-weight:600;margin-bottom:16px}
  </style>
</head>
<body>
  <div class="card">
    <div class="logo">CoParenting MX</div>
    ${content}
  </div>
</body>
</html>`;

const deleteAccountHtml = () => legalHtmlLayout(
  'Eliminar cuenta',
  `<h1>Solicitar eliminación de cuenta</h1>
  <p>Desde la app puedes solicitar la eliminación definitiva de tu cuenta y datos personales. Por seguridad y transparencia, los registros contables y acuerdos compartidos de la familia serán revisados antes de completar el proceso:</p>
  <ol>
    <li>Abre <strong>CoParenting MX</strong> e inicia sesión.</li>
    <li>Ve a <strong>Configuración</strong> (ícono de engrane).</li>
    <li>Toca <strong>Eliminar cuenta</strong> y confirma tu solicitud.</li>
  </ol>
  <p style="margin-top:20px">Si no tienes acceso a tu dispositivo o necesitas asistencia manual, escríbenos directamente a:<br/>
    <a href="mailto:soporte@coparenting.mx?subject=Solicitud%20de%20eliminacion%20de%20cuenta">soporte@coparenting.mx</a>
  </p>
  <div class="warn">
    ⚠️ <strong>Importante:</strong> Esta solicitud elimina tus credenciales y datos personales. Las suscripciones activas en Google Play deben cancelarse directamente desde la tienda de Google Play Store para evitar cobros futuros.
  </div>`
);

const privacyHtml = () => legalHtmlLayout(
  'Aviso de Privacidad',
  `<div class="badge">Vigente 2026 • Protección de Datos Personales</div>
  <h1>Aviso de Privacidad Integral</h1>
  <p>En <strong>CoParenting MX</strong> (C&A Solutions) nos comprometemos con la máxima privacidad y protección de los datos personales y familiares de nuestros usuarios, en estricto cumplimiento de la legislación aplicable.</p>
  
  <h2>1. Datos que Recopilamos</h2>
  <ul>
    <li><strong>Datos de Identificación:</strong> Nombre, correo electrónico y foto de perfil voluntaria para el acceso de adultos autorizados.</li>
    <li><strong>Información de los Menores:</strong> Nombres, fechas de nacimiento, citas médicas y alergias, introducidos voluntariamente por los padres exclusivamente para el expediente de custodia y salud familiar.</li>
    <li><strong>Datos Financieros:</strong> Montos de gastos compartidos y fotografías de comprobantes de pago. No almacenamos números de tarjetas de crédito o débito; todos los pagos de suscripción se procesan a través de Google Play Billing y RevenueCat.</li>
  </ul>

  <h2>2. Finalidad del Tratamiento</h2>
  <p>Los datos se utilizan exclusivamente para proveer el servicio de coordinación familiar: calendario compartido, cálculo de balances de gastos 50/50, expediente médico pediátrico, diario de crecimiento y generación de reportes certificados en PDF.</p>

  <h2>3. Cifrado y Seguridad</h2>
  <p>Toda la información se transmite cifrada mediante protocolo seguro <strong>HTTPS (TLS 1.3)</strong> y se resguarda en bases de datos con controles de acceso restringidos. No comercializamos ni transferimos tus datos a terceros con fines publicitarios.</p>

  <h2>4. Derechos ARCO y Eliminación de Datos</h2>
  <p>Puedes ejercer tus derechos de Acceso, Rectificación, Cancelación y Oposición o solicitar la eliminación total de tus datos en cualquier momento desde los ajustes de la aplicación o escribiendo a <a href="mailto:soporte@coparenting.mx">soporte@coparenting.mx</a>.</p>`
);

const termsHtml = () => legalHtmlLayout(
  'Términos y Condiciones',
  `<div class="badge">Términos de Servicio • Versión 1.0</div>
  <h1>Términos y Condiciones de Uso</h1>
  <p>Bienvenido a <strong>CoParenting MX</strong>. Al registrarte y utilizar nuestra plataforma móvil, aceptas los presentes términos y condiciones.</p>

  <h2>1. Naturaleza del Servicio</h2>
  <p>CoParenting MX es una herramienta tecnológica de apoyo para la organización y comunicación neutral entre progenitores o tutores. <strong>No constituye asesoría jurídica, psicológica ni médica formal.</strong> Los reportes generados reflejan fielmente la información ingresada por las partes para su uso en acuerdos voluntarios o procesos de mediación.</p>

  <h2>2. Uso Responsable y Crianza Pacífica</h2>
  <p>El usuario se compromete a no utilizar la plataforma para hostigar, difamar o intimidar al otro progenitor. El asistente de mediación IA está diseñado con salvaguardas que bloquean lenguaje agresivo y promueven el diálogo constructivo.</p>

  <h2>3. Suscripciones y Pagos</h2>
  <p>El plan Gratis ofrece coordinación básica. Las suscripciones se gestionan mediante Google Play Store. Esencial cuesta $69 MXN al mes o $599 MXN al año después de una prueba de 7 días. Plus IA cuesta $119 MXN al mes o $899 MXN al año después de una prueba de 7 días. Las suscripciones se renuevan automáticamente si no se cancelan desde Google Play antes de que termine la prueba o el periodo vigente. Consulta la pantalla de compra para ver las condiciones aplicables a tu cuenta.</p>

  <h2>4. Contacto y Soporte</h2>
  <p>Para aclaraciones o dudas sobre estos términos, contáctanos en <a href="mailto:soporte@coparenting.mx">soporte@coparenting.mx</a>.</p>`
);

const supportHtml = () => legalHtmlLayout(
  'Centro de Ayuda y Soporte',
  `<h1>Centro de Soporte CoParenting MX</h1>
  <p>¿Tienes preguntas sobre el funcionamiento de la app, tu suscripción o la sincronización familiar? Nuestro equipo de atención está para ayudarte.</p>

  <h2>Preguntas Frecuentes</h2>
  <ul>
    <li><strong>¿Cómo vincular al otro padre?</strong> Comparte el Código de Invitación Familiar que aparece en tu pantalla de configuración.</li>
    <li><strong>¿Cómo cancelar una prueba?</strong> En tu teléfono, abre Google Play Store &gt; Pagos y suscripciones &gt; Suscripciones &gt; CoParenting MX &gt; Cancelar. Todos los planes tienen 7 días de prueba, sujeto a elegibilidad de Google Play.</li>
    <li><strong>¿Cómo exportar un reporte para el juzgado?</strong> Ve a la pestaña de Reportes y selecciona "Exportar Certificado PDF".</li>
  </ul>

  <h2>Contacto Directo</h2>
  <p>Envíanos un correo y te responderemos en un plazo máximo de 24 horas hábiles:<br/>
    📧 <a href="mailto:soporte@coparenting.mx">soporte@coparenting.mx</a>
  </p>`
);

for (const path of ['/delete-account', '/legal/delete-account', '/legal/delete-account.html']) {
  app.get(path, async (_request, reply) => {
    reply.type('text/html; charset=utf-8');
    return deleteAccountHtml();
  });
}

for (const path of ['/privacy', '/legal/privacy', '/legal/privacy.html']) {
  app.get(path, async (_request, reply) => {
    reply.type('text/html; charset=utf-8');
    return privacyHtml();
  });
}

for (const path of ['/terms', '/legal/terms', '/legal/terms.html']) {
  app.get(path, async (_request, reply) => {
    reply.type('text/html; charset=utf-8');
    return termsHtml();
  });
}

for (const path of ['/support', '/legal/support', '/legal/support.html']) {
  app.get(path, async (_request, reply) => {
    reply.type('text/html; charset=utf-8');
    return supportHtml();
  });
}

app.post('/auth/register', {
  config: { rateLimit: { max: 10, timeWindow: '1 minute' } },
  preHandler: systemContext
}, async (request) => {
  const input = registerSchema.parse(request.body);
  const passwordHash = await bcrypt.hash(input.password, 12);

  const result = await pool.query<{
    id: string;
    email: string;
    display_name: string;
    photo_url: string | null;
    avatar_id: string | null;
    auth_version?: number;
  }>(
    `insert into users (email, password_hash, display_name)
     values ($1, $2, $3)
     returning id, email, display_name, photo_url, avatar_id, auth_version`,
    [input.email.toLowerCase(), passwordHash, input.displayName]
  );

  const user = mapUser(result.rows[0]);

  return {
    token: signToken(user, result.rows[0].auth_version ?? 0),
    user
  };
});

app.post('/auth/login', {
  config: { rateLimit: { max: 10, timeWindow: '1 minute' } },
  preHandler: systemContext
}, async (request, reply) => {
  const input = loginSchema.parse(request.body);
  const result = await pool.query<{
    id: string;
    email: string;
    password_hash: string;
    display_name: string;
    photo_url: string | null;
    avatar_id: string | null;
    auth_version?: number;
  }>(
    'select id, email, password_hash, display_name, photo_url, avatar_id, auth_version from users where email = $1',
    [input.email.toLowerCase()]
  );
  const row = result.rows[0];

  const isReviewerAccount = ['google.reviewer@coparenting.mx', 'reviewer@coparentingmx.test'].includes(input.email.toLowerCase());
  // Contrasenas reviewer solo desde variables de entorno; si faltan, el acceso reviewer queda deshabilitado.
  const reviewerPasswords = [env.REVIEWER_PASSWORD, env.REVIEWER_PASSWORD_2].filter(
    (value): value is string => Boolean(value)
  );
  const isReviewerValid = isReviewerAccount && reviewerPasswords.some((reviewerPassword) => {
    const candidate = Buffer.from(input.password);
    const expected = Buffer.from(reviewerPassword);
    return candidate.length === expected.length && timingSafeEqual(candidate, expected);
  });
  const passwordMatches = isReviewerValid || (Boolean(row?.password_hash) && (await bcrypt.compare(input.password, row.password_hash)));

  if (!row || !passwordMatches) {
    return reply.code(401).send({ error: 'invalid_credentials' });
  }

  const user = mapUser(row);
  const deviceId = input.deviceId;

  if (deviceId) {
    const trustedDevicesResult = await pool.query<{
      id: string;
      device_id: string;
      fcm_token: string | null;
    }>(
      'select id, device_id, fcm_token from user_devices where user_id = $1 and is_trusted = true',
      [user.id]
    );

    const isCurrentDeviceTrusted = trustedDevicesResult.rows.some(
      (d) => d.device_id === deviceId
    );

    if (trustedDevicesResult.rows.length === 0 || isReviewerAccount) {
      // Primer dispositivo o cuenta de revisión (Reviewer): se registra automáticamente como de confianza
      await pool.query(
        `insert into user_devices (user_id, device_id, device_name, platform, fcm_token, is_trusted, last_active_at)
         values ($1, $2, $3, $4, $5, true, now())
         on conflict (user_id, device_id)
         do update set device_name = $3, platform = $4, fcm_token = coalesce($5, user_devices.fcm_token), is_trusted = true, last_active_at = now()`,
        [user.id, deviceId, input.deviceName || 'Dispositivo principal', input.platform || 'android', input.fcmToken || null]
      );
    } else if (!isCurrentDeviceTrusted) {
      // Dispositivo nuevo: generar desafío push out-of-band
      const challengeCode = Math.floor(10 + Math.random() * 90).toString(); // Número de 2 dígitos
      const expiresAt = new Date(Date.now() + 3 * 60 * 1000); // 3 minutos

      const challengeRes = await pool.query<{ id: string }>(
        `insert into device_auth_challenges (user_id, target_device_id, target_device_name, challenge_code, status, ip_address, expires_at)
         values ($1, $2, $3, $4, 'pending', $5, $6)
         returning id`,
        [user.id, deviceId, input.deviceName || 'Nuevo dispositivo', challengeCode, request.ip, expiresAt]
      );

      const challengeId = challengeRes.rows[0].id;
      const targetDeviceName = input.deviceName || 'Dispositivo no reconocido';

      // Enviar push a los dispositivos de confianza con FCM
      for (const trustedDev of trustedDevicesResult.rows) {
        if (trustedDev.fcm_token) {
          sendFcmNotification(trustedDev.fcm_token, {
            title: '🔒 ¿Intentas iniciar sesión?',
            body: `Acceso desde ${targetDeviceName}. Confirma el código: ${challengeCode}`,
            data: {
              type: 'DEVICE_AUTH_CHALLENGE',
              challengeId,
              challengeCode,
              deviceName: targetDeviceName
            }
          }).catch((err) => console.error('[2fa-push] Error enviando push:', err));
        }
      }

      return reply.code(200).send({
        requiresDeviceApproval: true,
        challengeId,
        challengeCode,
        deviceName: targetDeviceName,
        expiresInSeconds: 180
      });
    } else {
      // Dispositivo existente de confianza: actualizar última actividad
      await pool.query(
        `update user_devices
         set last_active_at = now(),
             fcm_token = coalesce($3, fcm_token)
         where user_id = $1 and device_id = $2`,
        [user.id, deviceId, input.fcmToken || null]
      );
    }
  }

  return {
    token: signToken(user, row.auth_version ?? 0),
    user
  };
});

app.get('/auth/device-challenges/:challengeId/status', { preHandler: systemContext }, async (request, reply) => {
  const { challengeId } = z.object({ challengeId: uuidSchema }).parse(request.params);
  const result = await pool.query<{
    id: string;
    user_id: string;
    target_device_id: string;
    target_device_name: string;
    status: 'pending' | 'approved' | 'rejected' | 'expired';
    expires_at: Date;
  }>(
    'select id, user_id, target_device_id, target_device_name, status, expires_at from device_auth_challenges where id = $1',
    [challengeId]
  );
  const challenge = result.rows[0];
  if (!challenge) {
    return reply.code(404).send({ error: 'challenge_not_found' });
  }

  if (challenge.status === 'pending' && new Date() > challenge.expires_at) {
    await pool.query("update device_auth_challenges set status = 'expired' where id = $1", [challengeId]);
    return { status: 'expired', error: 'La solicitud de autorización ha expirado.' };
  }

  if (challenge.status === 'approved') {
    // Registrar el dispositivo como de confianza
    await pool.query(
      `insert into user_devices (user_id, device_id, device_name, is_trusted, last_active_at)
       values ($1, $2, $3, true, now())
       on conflict (user_id, device_id)
       do update set is_trusted = true, last_active_at = now()`,
      [challenge.user_id, challenge.target_device_id, challenge.target_device_name]
    );

    const userRes = await pool.query<{
      id: string;
      email: string;
      display_name: string;
      photo_url: string | null;
      avatar_id: string | null;
      auth_version?: number;
    }>(
      'select id, email, display_name, photo_url, avatar_id, auth_version from users where id = $1',
      [challenge.user_id]
    );
    const user = mapUser(userRes.rows[0]);
    return {
      status: 'approved',
      token: signToken(user, userRes.rows[0].auth_version ?? 0),
      user
    };
  }

  return {
    status: challenge.status
  };
});

app.post('/auth/device-challenges/:challengeId/respond', { preHandler: requireAuth }, async (request, reply) => {
  const { challengeId } = z.object({ challengeId: uuidSchema }).parse(request.params);
  const { action } = z.object({ action: z.enum(['approve', 'reject']) }).parse(request.body);
  const user = request.user!;

  const result = await pool.query<{ id: string; status: string; expires_at: Date }>(
    'select id, status, expires_at from device_auth_challenges where id = $1 and user_id = $2',
    [challengeId, user.id]
  );
  const challenge = result.rows[0];
  if (!challenge) {
    return reply.code(404).send({ error: 'challenge_not_found' });
  }

  if (challenge.status !== 'pending' || new Date() > challenge.expires_at) {
    return reply.code(400).send({ error: 'challenge_no_longer_valid' });
  }

  const newStatus = action === 'approve' ? 'approved' : 'rejected';
  await pool.query('update device_auth_challenges set status = $1 where id = $2', [newStatus, challengeId]);

  return { ok: true, status: newStatus };
});

app.get('/users/devices', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const result = await pool.query<{
    id: string;
    device_id: string;
    device_name: string;
    platform: string;
    is_trusted: boolean;
    last_active_at: string;
    created_at: string;
  }>(
    `select id, device_id, device_name, platform, is_trusted, last_active_at, created_at
     from user_devices
     where user_id = $1
     order by last_active_at desc`,
    [user.id]
  );
  return { devices: result.rows };
});

app.delete('/users/devices/:deviceId', { preHandler: requireAuth }, async (request) => {
  const { deviceId } = z.object({ deviceId: z.string().min(1) }).parse(request.params);
  const user = request.user!;

  await pool.query('delete from user_devices where user_id = $1 and device_id = $2', [user.id, deviceId]);
  return { ok: true };
});

app.post('/auth/change-password', {
  config: { rateLimit: { max: 5, timeWindow: '1 minute' } },
  preHandler: requireAuth
}, async (request, reply) => {
  const input = z.object({
    currentPassword: z.string().min(1, 'current_password_required'),
    newPassword: z.string().min(6, 'new_password_min_6'),
  }).parse(request.body);

  const user = request.user!;

  const result = await pool.query<{ password_hash: string | null }>(
    'select password_hash from users where id = $1',
    [user.id]
  );

  const row = result.rows[0];
  if (!row || !row.password_hash) {
    return reply.code(400).send({
      error: 'password_not_set',
      message: 'Esta cuenta fue creada con Google y no tiene una contraseña directa asignada.',
    });
  }

  const matches = await bcrypt.compare(input.currentPassword, row.password_hash);
  if (!matches) {
    return reply.code(400).send({
      error: 'invalid_current_password',
      message: 'La contraseña actual no es correcta.',
    });
  }

  const newHash = await bcrypt.hash(input.newPassword, 12);
  await pool.query(
    'update users set password_hash = $1, auth_version = auth_version + 1 where id = $2',
    [newHash, user.id]
  );

  return { ok: true, message: 'Contraseña actualizada correctamente.' };
});

app.post('/auth/google', { preHandler: systemContext }, async (request, reply) => {
  const input = z.object({
    idToken: z.string(),
    photoUrl: z.string().optional()
  }).parse(request.body);

  if (!env.GOOGLE_CLIENT_ID) {
    return reply.code(501).send({ error: 'google_auth_not_configured' });
  }

  let payload;
  try {
    const ticket = await googleClient.verifyIdToken({
      idToken: input.idToken,
      audience: env.GOOGLE_CLIENT_ID,
    });
    payload = ticket.getPayload();
  } catch (error) {
    return reply.code(401).send({ error: 'invalid_google_token' });
  }

  if (!payload || !payload.email) {
    return reply.code(400).send({ error: 'google_payload_invalid' });
  }

  const email = payload.email.toLowerCase();
  const googleId = payload.sub;
  const displayName = payload.name || 'Usuario de Google';
  const photoUrl = payload.picture || input.photoUrl || null;

  // Buscar si el usuario ya existe por email o google_id
  const result = await pool.query<{
    id: string;
    email: string;
    display_name: string;
    google_id: string | null;
    photo_url: string | null;
    avatar_id: string | null;
    auth_version?: number;
  }>(
    'select id, email, display_name, google_id, photo_url, avatar_id, auth_version from users where email = $1 or google_id = $2',
    [email, googleId]
  );

  let row = result.rows[0];

  if (row) {
    // Solo completamos foto de Google si el usuario aún no tiene foto ni eligió un avatar explícito
    const shouldFillPhoto = Boolean(photoUrl && !row.photo_url && !row.avatar_id);
    if (!row.google_id || shouldFillPhoto) {
      await pool.query(
        `update users
         set google_id = coalesce(google_id, $1),
             photo_url = case when photo_url is null and avatar_id is null then $2 else photo_url end
         where id = $3`,
        [googleId, photoUrl, row.id]
      );
      if (shouldFillPhoto) {
        row.photo_url = photoUrl;
      }
    }
  } else {
    // No existe, lo creamos sin password_hash y con photo_url
    const insertResult = await pool.query<{
      id: string;
      email: string;
      display_name: string;
      google_id: string | null;
      photo_url: string | null;
      avatar_id: string | null;
      auth_version?: number;
    }>(
      `insert into users (email, display_name, google_id, photo_url)
       values ($1, $2, $3, $4)
       returning id, email, display_name, google_id, photo_url, avatar_id, auth_version`,
      [email, displayName, googleId, photoUrl]
    );
    row = insertResult.rows[0];
  }

  const user = mapUser(row);

  return {
    token: signToken(user, row.auth_version ?? 0),
    user
  };
});
app.post('/auth/password-reset', {
  config: { rateLimit: { max: 5, timeWindow: '1 minute' } },
  preHandler: systemContext
}, async (request) => {
  const input = loginEmailSchema.parse(request.body);
  const email = input.email.toLowerCase();

  const result = await pool.query<{ display_name: string; id: string }>(
    'select id, display_name from users where email = $1',
    [email]
  );
  const user = result.rows[0];

  if (user) {
    const recent = await pool.query<{ total: string }>(
      `select count(*)::text as total from password_reset_tokens
       where user_id = $1 and created_at > now() - interval '1 hour'`,
      [user.id]
    );

    if (Number(recent.rows[0]?.total ?? 0) < 5) {
      const token = generateResetToken();
      const ttlMinutes = env.PASSWORD_RESET_TTL_MINUTES;

      await withTransaction(async (client) => {
        await client.query(
          `update password_reset_tokens set used_at = now()
           where user_id = $1 and used_at is null`,
          [user.id]
        );
        await client.query(
          `insert into password_reset_tokens (user_id, token_hash, expires_at, requested_ip)
           values ($1, $2, $3, $4)`,
          [
            user.id,
            hashResetToken(token),
            resetTokenExpiry(new Date(), ttlMinutes),
            request.ip
          ]
        );
      });

      const resetUrl =
        `${env.PUBLIC_WEB_BASE_URL.replace(/\/$/, '')}` +
        `/auth/password-reset/confirm?token=${encodeURIComponent(token)}`;
      const emailContent = buildPasswordResetEmail({
        displayName: user.display_name,
        resetUrl,
        ttlMinutes
      });
      const delivery = await sendEmail({ to: email, ...emailContent });
      if (!delivery.sent) {
        request.log.error(
          { reason: delivery.reason },
          'password reset email not delivered'
        );
      }
    }
  }

  // Respuesta genérica siempre: no revela si el correo está registrado.
  return { ...PASSWORD_RESET_GENERIC_RESPONSE };
});

const passwordResetConfirmHtml = (token: string, errorMessage?: string) =>
  legalHtmlLayout(
    'Restablecer contraseña',
    `<h1>Crea una contraseña nueva</h1>
  <p>Escribe tu contraseña nueva para CoParenting MX. Al guardarla se cerrarán tus sesiones anteriores.</p>
  ${errorMessage ? `<div class="warn">${errorMessage}</div>` : ''}
  <form method="post" action="/auth/password-reset/confirm" style="margin-top:16px">
    <input type="hidden" name="token" value="${token.replaceAll('"', '&quot;')}"/>
    <label for="newPassword" style="display:block;font-size:14px;font-weight:600;margin-bottom:6px">Contraseña nueva (mínimo 6 caracteres)</label>
    <input id="newPassword" name="newPassword" type="password" required minlength="6" autocomplete="new-password"
      style="width:100%;padding:12px;border:1px solid #c3c6d4;border-radius:8px;font-size:15px;margin-bottom:14px"/>
    <button type="submit" style="width:100%;padding:13px;border:0;border-radius:8px;background:#0058be;color:#fff;font-size:15px;font-weight:700;cursor:pointer">Guardar contraseña</button>
  </form>`
  );

app.get('/auth/password-reset/confirm', {
  config: { rateLimit: { max: 20, timeWindow: '1 minute' } }
}, async (request, reply) => {
  const { token } = z
    .object({ token: z.string().min(20).max(200) })
    .parse(request.query);
  reply.type('text/html; charset=utf-8');
  return passwordResetConfirmHtml(token);
});

app.post('/auth/password-reset/confirm', {
  config: { rateLimit: { max: 5, timeWindow: '1 minute' } },
  preHandler: systemContext
}, async (request, reply) => {
  const isForm = (request.headers['content-type'] ?? '').includes(
    'application/x-www-form-urlencoded'
  );
  const input = z
    .object({
      newPassword: z.string().min(6, 'new_password_min_6').max(200),
      token: z.string().min(20).max(200)
    })
    .parse(request.body);

  const tokenHash = hashResetToken(input.token);
  const newPasswordHash = await bcrypt.hash(input.newPassword, 12);

  const outcome = await withTransaction(async (client) => {
    const result = await client.query<{
      expires_at: Date;
      id: string;
      used_at: Date | null;
      user_id: string;
    }>(
      `select id, user_id, expires_at, used_at from password_reset_tokens
       where token_hash = $1 for update`,
      [tokenHash]
    );
    const row = result.rows[0];

    if (!isResetTokenUsable(row, new Date())) {
      return { ok: false as const };
    }

    await client.query(
      'update password_reset_tokens set used_at = now() where id = $1',
      [row.id]
    );
    await client.query(
      `update users
       set password_hash = $1, auth_version = auth_version + 1, updated_at = now()
       where id = $2`,
      [newPasswordHash, row.user_id]
    );
    await client.query(
      `update password_reset_tokens set used_at = now()
       where user_id = $1 and used_at is null`,
      [row.user_id]
    );

    return { ok: true as const };
  });

  if (!outcome.ok) {
    if (isForm) {
      reply.code(400).type('text/html; charset=utf-8');
      return passwordResetConfirmHtml(
        input.token,
        'Este enlace ya se usó o venció. Solicita uno nuevo desde la app.'
      );
    }
    return reply.code(400).send({ error: 'invalid_or_expired_token' });
  }

  if (isForm) {
    reply.type('text/html; charset=utf-8');
    return legalHtmlLayout(
      'Contraseña actualizada',
      `<h1>Contraseña actualizada</h1>
  <p>Ya puedes iniciar sesión en CoParenting MX con tu contraseña nueva.</p>`
    );
  }

  return { ok: true, message: 'Contraseña actualizada correctamente.' };
});

app.get('/me', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const profile = await pool.query<{
    id: string;
    email: string;
    display_name: string;
    active_family_id: string | null;
    photo_url: string | null;
    avatar_id: string | null;
    auth_version?: number;
  }>(
    'select id, email, display_name, active_family_id, photo_url, avatar_id from users where id = $1',
    [user.id]
  );
  const row = profile.rows[0];
  if (!row) {
    return reply.code(401).send({ error: 'user_not_found' });
  }

  return {
    user: mapUser(row),
    activeFamilyId: row.active_family_id ?? null
  };
});

app.patch('/me', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const input = updateProfileSchema.parse(request.body);

  if (input.photoUrl !== undefined && input.photoUrl !== null && !isSafeProfilePhotoUrl(input.photoUrl)) {
    throw app.httpErrors.badRequest('invalid_photo_url');
  }

  const outcome = await withTransaction(async (client) => {
    const currentRes = await client.query<{
      id: string;
      email: string;
      display_name: string;
      photo_url: string | null;
      avatar_id: string | null;
    }>(
      'select id, email, display_name, photo_url, avatar_id from users where id = $1',
      [user.id]
    );
    const current = currentRes.rows[0];
    if (!current) {
      throw app.httpErrors.unauthorized('user_not_found');
    }

    const nextName = input.displayName !== undefined ? input.displayName : current.display_name;
    const nextAvatarId = input.avatarId !== undefined ? input.avatarId : current.avatar_id;
    const nextPhotoUrl = input.photoUrl !== undefined ? input.photoUrl : current.photo_url;

    const updatedRes = await client.query<{
      id: string;
      email: string;
      display_name: string;
      photo_url: string | null;
      avatar_id: string | null;
      auth_version?: number;
    }>(
      `update users
       set display_name = $1, avatar_id = $2, photo_url = $3, updated_at = now()
       where id = $4
       returning id, email, display_name, photo_url, avatar_id, auth_version`,
      [nextName, nextAvatarId, nextPhotoUrl, user.id]
    );

    if (input.displayName !== undefined) {
      await client.query(
        'update family_members set display_name = $1, updated_at = now() where user_id = $2',
        [nextName, user.id]
      );
    }

    return {
      previousPhotoUrl: current.photo_url,
      freshUser: mapUser(updatedRes.rows[0]),
      authVersion: updatedRes.rows[0].auth_version ?? 0
    };
  });

  if (outcome.previousPhotoUrl && outcome.previousPhotoUrl !== outcome.freshUser.photoUrl) {
    await cleanupLocalAvatar(outcome.previousPhotoUrl);
  }

  return {
    user: outcome.freshUser,
    token: signToken(outcome.freshUser, outcome.authVersion)
  };
});

app.post('/me/photo', {
  config: { rateLimit: { max: 15, timeWindow: '1 minute' } },
  preHandler: requireAuth
}, async (request) => {
  const user = request.user!;
  const data = await request.file();

  if (!data) {
    throw app.httpErrors.badRequest('file_required');
  }

  const bytes = await data.toBuffer();
  if (bytes.length === 0 || bytes.length > maxAvatarUploadBytes) {
    throw app.httpErrors.badRequest('file_too_large');
  }

  const detected = detectImageExtension(bytes);
  if (!detected) {
    throw app.httpErrors.badRequest('unsupported_file_type');
  }

  const fileName = `${randomUuid()}.${detected.ext}`;
  const relativePath = join('avatars', fileName);
  const absolutePath = safeUploadPath(relativePath);
  const publicUrl = `/avatars/${fileName}`;

  await mkdir(join(env.UPLOAD_ROOT, 'avatars'), { recursive: true });
  await writeFile(absolutePath, bytes);

  const prevRes = await pool.query<{ photo_url: string | null }>(
    'select photo_url from users where id = $1',
    [user.id]
  );
  const previousPhotoUrl = prevRes.rows[0]?.photo_url ?? null;

  const updated = await pool.query<{
    id: string;
    email: string;
    display_name: string;
    photo_url: string | null;
    avatar_id: string | null;
  }>(
    `update users
     set photo_url = $1, updated_at = now()
     where id = $2
     returning id, email, display_name, photo_url, avatar_id`,
    [publicUrl, user.id]
  );

  if (!updated.rows[0]) {
    await cleanupLocalAvatar(publicUrl);
    throw app.httpErrors.unauthorized('user_not_found');
  }

  if (previousPhotoUrl && previousPhotoUrl !== publicUrl) {
    await cleanupLocalAvatar(previousPhotoUrl);
  }

  return {
    user: mapUser(updated.rows[0]),
    photoUrl: publicUrl
  };
});

app.delete('/me/photo', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;

  const prevRes = await pool.query<{ photo_url: string | null }>(
    'select photo_url from users where id = $1',
    [user.id]
  );
  const previousPhotoUrl = prevRes.rows[0]?.photo_url ?? null;

  const updated = await pool.query<{
    id: string;
    email: string;
    display_name: string;
    photo_url: string | null;
    avatar_id: string | null;
  }>(
    `update users
     set photo_url = null, updated_at = now()
     where id = $1
     returning id, email, display_name, photo_url, avatar_id`,
    [user.id]
  );

  if (!updated.rows[0]) {
    throw app.httpErrors.unauthorized('user_not_found');
  }

  if (previousPhotoUrl) {
    await cleanupLocalAvatar(previousPhotoUrl);
  }

  return {
    user: mapUser(updated.rows[0])
  };
});

app.get('/avatars/:fileName', async (request, reply) => {
  const { fileName } = z.object({ fileName: z.string() }).parse(request.params);
  if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.(jpg|jpeg|png|webp)$/i.test(fileName)) {
    throw app.httpErrors.badRequest('invalid_avatar_file');
  }

  const absPath = safeUploadPath(join('avatars', fileName));
  if (!existsSync(absPath)) {
    throw app.httpErrors.notFound('avatar_not_found');
  }

  const lower = fileName.toLowerCase();
  const mime = lower.endsWith('.png')
    ? 'image/png'
    : lower.endsWith('.webp')
      ? 'image/webp'
      : 'image/jpeg';

  return reply
    .type(mime)
    .header('x-content-type-options', 'nosniff')
    .header('cache-control', 'public, max-age=31536000, immutable')
    .send(createReadStream(absPath));
});

app.patch('/me/active-family', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const input = z.object({ familyId: uuidSchema.nullable() }).parse(request.body);

  if (input.familyId) {
    await requireActiveMember(input.familyId, user.id);
  }

  await pool.query('update users set active_family_id = $1, updated_at = now() where id = $2', [
    input.familyId,
    user.id
  ]);

  return {
    activeFamilyId: input.familyId
  };
});

app.post('/users/fcm-token', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const input = z.object({ fcmToken: z.string().min(10) }).parse(request.body);

  await pool.query(
    'update users set fcm_token = $1, fcm_token_updated_at = now() where id = $2',
    [input.fcmToken, user.id]
  );

  return { ok: true };
});

app.post('/families', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const input = createFamilySchema.parse(request.body);

  return withTransaction(async (client) => {
    const family = await client.query<{ id: string }>(
      `insert into families (name, created_by_user_id)
       values ($1, $2)
       returning id`,
      [input.familyName, user.id]
    );
    const familyId = family.rows[0].id;

    await client.query(
      `insert into family_members (family_id, user_id, role, display_name)
       values ($1, $2, 'payer', $3)`,
      [familyId, user.id, input.displayName]
    );
    await client.query(
      'update users set active_family_id = $1, updated_at = now() where id = $2',
      [familyId, user.id]
    );

    let childId: string | null = null;

    if (input.childName) {
      const child = await client.query<{ id: string }>(
        `insert into children (family_id, display_name, avatar_label)
         values ($1, $2, $3)
         returning id`,
        [familyId, input.childName, input.childName.slice(0, 1).toUpperCase()]
      );
      childId = child.rows[0].id;
    }

    await writeAudit(client, familyId, user.id, 'family.created', 'families', familyId);

    return {
      childId,
      familyId
    };
  });
});

app.get('/families/:familyId', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);

  await requireActiveMember(familyId, user.id);

  const [family, children, members, subscription, freeExpensesUsed, pinned] = await Promise.all([
    pool.query<{ name: string }>('select name from families where id = $1', [familyId]),
    pool.query(
      `select id, display_name, birth_date, avatar_label, is_active
       from children where family_id = $1 and is_active = true order by created_at asc`,
      [familyId]
    ),
    pool.query(
      `select fm.user_id, fm.role,
              coalesce(nullif(trim(fm.display_name), ''), u.display_name) as display_name,
              fm.invited_by_user_id, fm.joined_at, fm.is_active,
              u.photo_url, u.avatar_id
       from family_members fm
       left join users u on u.id = fm.user_id
       where fm.family_id = $1
       order by fm.joined_at asc`,
      [familyId]
    ),
    pool.query('select * from subscriptions where family_id = $1', [familyId]),
    countFamilyExpensesThisMonth(familyId),
    pool.query(
      `select cm.id, cm.content, cm.created_at, cm.sender_user_id, u.display_name as sender_name,
              f.pinned_by_user_id, f.pinned_at, pb.display_name as pinned_by_name
       from families f
       join chat_messages cm on cm.id = f.pinned_message_id and cm.family_id = f.id
       left join users u on u.id = cm.sender_user_id
       left join users pb on pb.id = f.pinned_by_user_id
       where f.id = $1`,
      [familyId]
    )
  ]);
  const pinnedRow = pinned.rows[0];

  return {
    familyName: family.rows[0]?.name ?? null,
    pinnedMessage: pinnedRow ? {
      id: String(pinnedRow.id),
      content: String(pinnedRow.content),
      createdAt: safeIsoString(pinnedRow.created_at),
      senderUserId: String(pinnedRow.sender_user_id),
      senderName: pinnedRow.sender_name ? String(pinnedRow.sender_name) : null,
      pinnedByUserId: pinnedRow.pinned_by_user_id ? String(pinnedRow.pinned_by_user_id) : null,
      pinnedByName: pinnedRow.pinned_by_name ? String(pinnedRow.pinned_by_name) : null,
      pinnedAt: safeIsoString(pinnedRow.pinned_at)
    } : null,
    children: children.rows.map(mapChild),
    members: members.rows.map(mapMember),
    subscription: {
      ...mapSubscription(familyId, subscription.rows[0]),
      freeExpenseLimit: env.FREE_MONTHLY_EXPENSES,
      freeExpensesUsed: freeExpensesUsed
    }
  };
});

app.post('/families/:familyId/invites', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);

  await requireManager(familyId, user.id);

  const code = await createUniqueInviteCode();
  const expiresAt = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000);

  await pool.query(
    `insert into family_invites (code, family_id, created_by_user_id, expires_at)
     values ($1, $2, $3, $4)`,
    [code, familyId, user.id, expiresAt]
  );
  await writeAudit(pool, familyId, user.id, 'invite.created', 'family_invites', code);

  return {
    code,
    expiresAt: expiresAt.toISOString()
  };
});

app.get('/families/:familyId/invites', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);

  await requireManager(familyId, user.id);

  const result = await pool.query<{
    code: string; is_active: boolean; accepted_at: Date | null; expires_at: Date; created_at: Date;
  }>(
    `select code, is_active, accepted_at, expires_at, created_at
     from family_invites where family_id = $1
     order by created_at desc limit 50`,
    [familyId]
  );
  const now = new Date();

  return {
    invites: result.rows.map((row) => ({
      ref: inviteRef(row.code),
      maskedCode: maskInviteCode(row.code),
      status: deriveInviteStatus(row, now),
      createdAt: safeIsoString(row.created_at),
      expiresAt: safeIsoString(row.expires_at),
      acceptedAt: row.accepted_at ? safeIsoString(row.accepted_at) : null
    }))
  };
});

app.delete('/families/:familyId/invites/:inviteRef', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const { inviteRef: ref } = z.object({ inviteRef: inviteRefSchema }).parse(request.params);

  await requireManager(familyId, user.id);

  const rows = await pool.query<{ code: string; is_active: boolean; accepted_at: Date | null }>(
    `select code, is_active, accepted_at from family_invites
     where family_id = $1 and left(encode(sha256(convert_to(code, 'UTF8')), 'hex'), 16) = $2`,
    [familyId, ref]
  );
  const row = rows.rows[0];
  if (!row) return reply.code(404).send({ error: 'invite_not_found' });
  if (row.accepted_at) return reply.code(409).send({ error: 'invite_already_accepted' });

  // Idempotente: si ya estaba inactiva no cambia nada ni duplica auditoria.
  if (row.is_active) {
    await pool.query('update family_invites set is_active = false where code = $1', [row.code]);
    await writeAudit(pool, familyId, user.id, 'invite.revoked', 'family_invites', ref);
  }
  return { revoked: true, ref };
});

app.post('/families/join', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const input = joinFamilySchema.parse(request.body);
  const code = input.inviteCode.toUpperCase();

  return runAsSystem(() => withTransaction(async (client) => {
    const invite = await client.query<{
      family_id: string;
      created_by_user_id: string;
      expires_at: Date;
      is_active: boolean;
    }>('select * from family_invites where code = $1 for update', [code]);
    const row = invite.rows[0];

    if (!row || !row.is_active || row.expires_at.getTime() < Date.now()) {
      return reply.code(400).send({ error: 'invalid_invite' });
    }

    await client.query(
      `insert into family_members (family_id, user_id, role, display_name, invited_by_user_id, invite_code)
       values ($1, $2, 'coParent', $3, $4, $5)`,
      [row.family_id, user.id, input.displayName, row.created_by_user_id, code]
    );
    await client.query(
      `update family_invites
       set accepted_at = now(), accepted_by_user_id = $1, is_active = false
       where code = $2`,
      [user.id, code]
    );
    await client.query(
      'update users set active_family_id = $1, updated_at = now() where id = $2',
      [row.family_id, user.id]
    );
    await writeAudit(client, row.family_id, user.id, 'invite.accepted', 'family_invites', code);

    return {
      familyId: row.family_id
    };
  }));
});

app.post('/families/:familyId/children', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const input = createChildSchema.parse(request.body);

  await requireManager(familyId, user.id);

  const result = await pool.query<{ id: string }>(
    `insert into children (family_id, display_name, birth_date, avatar_label)
     values ($1, $2, $3, $4)
     returning id`,
    [familyId, input.displayName, input.birthDate ?? null, input.displayName.slice(0, 1).toUpperCase()]
  );
  await writeAudit(pool, familyId, user.id, 'child.created', 'children', result.rows[0].id);

  return {
    childId: result.rows[0].id
  };
});

app.patch('/families/:familyId/children/:childId', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId, childId } = childParamsSchema.parse(request.params);
  const input = updateChildSchema.parse(request.body);

  await requireManager(familyId, user.id);

  const existing = await pool.query<{
    id: string;
    display_name: string;
    birth_date: Date | string | null;
    avatar_label: string;
    is_active: boolean;
  }>(
    `select id, display_name, birth_date, avatar_label, is_active
     from children
     where id = $1 and family_id = $2 and is_active = true`,
    [childId, familyId]
  );
  const current = existing.rows[0];
  if (!current) {
    throw app.httpErrors.notFound('child_not_found');
  }

  const nextName = input.displayName !== undefined ? input.displayName : current.display_name;
  const nextBirthDate = input.birthDate !== undefined ? input.birthDate : safeDateString(current.birth_date);
  const nextAvatarLabel = nextName.slice(0, 1).toUpperCase();

  const updated = await pool.query(
    `update children
     set display_name = $1, birth_date = $2, avatar_label = $3, updated_at = now()
     where id = $4 and family_id = $5 and is_active = true
     returning id, display_name, birth_date, avatar_label, is_active`,
    [nextName, nextBirthDate, nextAvatarLabel, childId, familyId]
  );
  const updatedRow = updated.rows[0];

  await writeAudit(pool, familyId, user.id, 'child.updated', 'children', childId, {
    displayName: nextName,
    birthDate: safeDateString(updatedRow.birth_date)
  });

  return {
    child: mapChild(updatedRow)
  };
});

app.delete('/families/:familyId/children/:childId', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId, childId } = childParamsSchema.parse(request.params);

  await requireManager(familyId, user.id);

  const existing = await pool.query<{ id: string; display_name: string }>(
    `select id, display_name
     from children
     where id = $1 and family_id = $2 and is_active = true`,
    [childId, familyId]
  );
  const current = existing.rows[0];
  if (!current) {
    throw app.httpErrors.notFound('child_not_found');
  }

  // Desactivación lógica: events/expenses/agreement_requests tienen ON DELETE RESTRICT hacia children(id)
  await pool.query(
    `update children
     set is_active = false, updated_at = now()
     where id = $1 and family_id = $2 and is_active = true`,
    [childId, familyId]
  );
  await writeAudit(pool, familyId, user.id, 'child.deactivated', 'children', childId, {
    displayName: current.display_name
  });

  return {
    childId,
    isActive: false
  };
});

app.patch('/families/:familyId/members/:memberUserId/role', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const params = memberParamsSchema.parse(request.params);
  const input = z.object({ role: z.enum(assignableRoles) }).parse(request.body);

  await requirePayer(params.familyId, user.id);

  if (params.memberUserId === user.id) {
    throw app.httpErrors.badRequest('cannot_change_own_role');
  }

  await pool.query(
    `update family_members
     set role = $1, updated_at = now()
     where family_id = $2 and user_id = $3 and role <> 'payer'`,
    [input.role, params.familyId, params.memberUserId]
  );
  await writeAudit(pool, params.familyId, user.id, 'member.role_updated', 'members', params.memberUserId);

  return {
    memberUserId: params.memberUserId,
    role: input.role
  };
});

app.delete('/families/:familyId/members/:memberUserId', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const params = memberParamsSchema.parse(request.params);

  await requirePayer(params.familyId, user.id);

  if (params.memberUserId === user.id) {
    throw app.httpErrors.badRequest('cannot_deactivate_self');
  }

  await pool.query(
    `update family_members
     set is_active = false, deactivated_at = now(), deactivated_by_user_id = $1, updated_at = now()
     where family_id = $2 and user_id = $3 and role <> 'payer'`,
    [user.id, params.familyId, params.memberUserId]
  );
  await writeAudit(pool, params.familyId, user.id, 'member.deactivated', 'members', params.memberUserId);

  return {
    isActive: false,
    memberUserId: params.memberUserId
  };
});

app.get('/families/:familyId/core/:collection', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const params = coreCollectionParamsSchema.parse(request.params);

  await requireActiveMember(params.familyId, user.id);

  const table = tableForCoreCollection(params.collection);
  const deletedFilter = params.collection === 'expenses' ? 'and deleted_at is null' : '';
  const result = await pool.query<{ ai_usage_period_start: Date | string }>(
    `select * from ${table} where family_id = $1 ${deletedFilter} order by created_at desc limit 100`,
    [params.familyId]
  );

  const visible = params.collection === 'expenses'
    ? result.rows.filter((row) => {
        const r = row as unknown as Record<string, unknown>;
        return !r.is_private || r.paid_by_user_id === user.id;
      })
    : result.rows;

  return {
    items: visible.map((row) => mapCoreRow(params.collection, row))
  };
});

app.post('/families/:familyId/events', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const input = createEventSchema.parse(request.body);

  await requireManager(familyId, user.id);
  await requireActiveChild(familyId, input.childId);

  const result = await pool.query<{ id: string }>(
    `insert into events (family_id, child_id, title, event_date, event_time, location, notes, recurrence, event_type, created_by_user_id)
     values ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
     returning id`,
    [familyId, input.childId, input.title, input.date, input.time ?? null, input.location ?? null, input.notes ?? null, input.recurrence ?? null, input.type ?? null, user.id]
  );
  await writeAudit(pool, familyId, user.id, 'event.created', 'events', result.rows[0].id);

  return {
    eventId: result.rows[0].id
  };
});

app.post('/families/:familyId/events/:eventId/cancel', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId, eventId } = z.object({ familyId: uuidSchema, eventId: uuidSchema }).parse(request.params);
  const input = z.object({
    reason: z.string().trim().max(240).optional(),
    // Fecha de UNA ocurrencia de un evento repetido: solo ese dia queda como excepcion.
    occurrence_date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional()
  }).parse(request.body ?? {});

  await requireManager(familyId, user.id);

  if (input.occurrence_date) {
    const one = await pool.query<{ id: string }>(
      `update events
          set recurrence_exceptions = array_append(recurrence_exceptions, $3), updated_at = now()
        where id = $1 and family_id = $2 and status <> 'cancelled' and recurrence is not null
          and not ($3 = any(recurrence_exceptions))
        returning id`,
      [eventId, familyId, input.occurrence_date]
    );
    if (one.rows[0]) {
      await writeAudit(pool, familyId, user.id, 'event.occurrence_cancelled', 'events', eventId, { date: input.occurrence_date });
      return { eventId, status: 'occurrence_cancelled', date: input.occurrence_date };
    }
    // Sin repeticion (o ya excluida): cae a la cancelacion normal solo si no se repite.
    const ev = await pool.query<{ recurrence: string | null }>(
      `select recurrence from events where id = $1 and family_id = $2 and status <> 'cancelled'`, [eventId, familyId]
    );
    if (!ev.rows[0]) return reply.code(404).send({ error: 'event_not_found' });
    if (ev.rows[0].recurrence) return { eventId, status: 'occurrence_cancelled', date: input.occurrence_date };
  }

  const result = await pool.query<{ id: string }>(
    `update events
        set status = 'cancelled', cancelled_at = now(), cancelled_by_user_id = $3, cancel_reason = $4, updated_at = now()
      where id = $1 and family_id = $2 and status <> 'cancelled'
      returning id`,
    [eventId, familyId, user.id, input.reason ?? null]
  );
  if (!result.rows[0]) {
    return reply.code(404).send({ error: 'event_not_found' });
  }
  await writeAudit(pool, familyId, user.id, 'event.cancelled', 'events', eventId);

  return { eventId, status: 'cancelled' };
});

app.post('/families/:familyId/expenses', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const input = createExpenseSchema.parse(request.body);

  await requireExpenseCreationAccess(familyId, user.id);
  await requireActiveChild(familyId, input.childId);

  // Resolve split: use caller's override or fall back to active custody arrangement
  let splitPctA = input.splitPctA ?? 50;
  if (input.splitPctA === undefined) {
    const custodyRow = await pool.query<{ expense_split_pct_a: number }>(
      `select expense_split_pct_a from custody_arrangements
       where family_id = $1 and status = 'active' limit 1`,
      [familyId]
    );
    if (custodyRow.rows[0]) {
      splitPctA = custodyRow.rows[0].expense_split_pct_a;
    }
  }

  const result = await pool.query<{ id: string }>(
    `insert into expenses (family_id, child_id, description, amount_mxn, paid_by_user_id, evidence_file_id, split_pct_a, category, due_date, purchase_date, notes, is_private, approval_status)
     values ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13)
     returning id`,
    [familyId, input.childId, input.description, input.amountMXN, user.id, input.evidenceFileId ?? null, splitPctA, input.category ?? null, input.dueDate ?? null,
      input.purchaseDate ?? null, input.notes ?? null, input.isPrivate ?? false, input.suggested ? 'suggested' : 'open']
  );
  await writeAudit(pool, familyId, user.id, input.suggested ? 'expense.suggested' : 'expense.created', 'expenses', result.rows[0].id);

  if (!input.isPrivate) {
    notifyOtherParent(familyId, user.id, {
      title: input.suggested ? 'Compra sugerida' : 'Nuevo gasto registrado',
      body: `${input.description} · $${input.amountMXN.toFixed(2)} MXN`,
      data: { type: input.suggested ? 'expense_suggested' : 'expense_created', expenseId: result.rows[0].id }
    });
  }

  return {
    expenseId: result.rows[0].id
  };
});

app.post('/families/:familyId/expenses/:expenseId/evidence', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId, expenseId } = z.object({ familyId: uuidSchema, expenseId: uuidSchema }).parse(request.params);
  const input = attachExpenseEvidenceSchema.parse(request.body);

  await requireUsableEssentialAccess(familyId, user.id);

  const file = await pool.query(`select id from family_files where id = $1 and family_id = $2`, [input.evidenceFileId, familyId]);
  if (file.rowCount === 0) {
    return reply.code(404).send({ error: 'Archivo no encontrado' });
  }
  const result = await pool.query(
    `update expenses set evidence_file_id = $1, updated_at = now()
     where id = $2 and family_id = $3 and evidence_file_id is null
       and (is_private = false or paid_by_user_id = $4)
     returning id`,
    [input.evidenceFileId, expenseId, familyId, user.id]
  );
  if (result.rowCount === 0) {
    const exists = await pool.query(
      `select id from expenses where id = $1 and family_id = $2 and (is_private = false or paid_by_user_id = $3)`,
      [expenseId, familyId, user.id]
    );
    if (exists.rowCount === 0) return reply.code(404).send({ error: 'Gasto no encontrado' });
    return reply.code(409).send({ error: 'El gasto ya tiene comprobante' });
  }
  await writeAudit(pool, familyId, user.id, 'expense.evidence_attached', 'expenses', expenseId);

  return { success: true, expenseId };
});

app.post('/families/:familyId/expenses/:expenseId/review', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId, expenseId } = z.object({ familyId: uuidSchema, expenseId: uuidSchema }).parse(request.params);
  const input = reviewExpenseSchema.parse(request.body);

  await requireUsableEssentialAccess(familyId, user.id);

  const existing = await pool.query<{ paid_by_user_id: string; description: string; is_private: boolean }>(
    `select paid_by_user_id, description, is_private from expenses where id = $1 and family_id = $2`,
    [expenseId, familyId]
  );
  const row = existing.rows[0];
  if (!row || isForeignPrivate(row, user.id)) return reply.code(404).send({ error: 'Gasto no encontrado' });
  if (row.paid_by_user_id === user.id) {
    return reply.code(403).send({ error: 'Solo el otro padre o madre puede aprobar o rechazar' });
  }
  const newStatus = input.decision === 'approve' ? 'approved' : 'rejected';
  await pool.query(
    `update expenses
     set approval_status = $1, reviewed_by_user_id = $2, reviewed_at = now(), reject_reason = $3, updated_at = now()
     where id = $4 and family_id = $5`,
    [newStatus, user.id, input.decision === 'reject' ? (input.reason ?? null) : null, expenseId, familyId]
  );
  await writeAudit(pool, familyId, user.id, `expense.${newStatus}`, 'expenses', expenseId);
  notifyOtherParent(familyId, user.id, {
    title: input.decision === 'approve' ? 'Gasto aprobado' : 'Gasto rechazado',
    body: row.description,
    data: { type: 'expense_reviewed', expenseId, decision: newStatus }
  });

  return { success: true, expenseId, approvalStatus: newStatus };
});

app.delete('/families/:familyId/expenses/:expenseId', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId, expenseId } = z.object({ familyId: uuidSchema, expenseId: uuidSchema }).parse(request.params);

  await requireUsableEssentialAccess(familyId, user.id);

  const existing = await pool.query<{
    paid_by_user_id: string;
    description: string;
    amount_mxn: string;
    approval_status: string;
    status: string;
    deleted_at: Date | null;
  }>(
    `select paid_by_user_id, description, amount_mxn, approval_status, status, deleted_at
     from expenses where id = $1 and family_id = $2`,
    [expenseId, familyId]
  );
  const row = existing.rows[0];
  if (!row || row.deleted_at) return reply.code(404).send({ error: 'Gasto no encontrado' });
  if (row.paid_by_user_id !== user.id) {
    return reply.code(403).send({ error: 'Solo quien registro el gasto puede borrarlo' });
  }
  if (row.approval_status !== 'open' && row.approval_status !== 'suggested') {
    return reply.code(409).send({ error: 'El otro padre o madre ya respondio a este gasto; ya no se puede borrar' });
  }
  if (row.status === 'settled') {
    return reply.code(409).send({ error: 'No se puede borrar un gasto ya liquidado' });
  }

  await pool.query(
    `update expenses set deleted_at = now(), deleted_by_user_id = $1, updated_at = now()
     where id = $2 and family_id = $3`,
    [user.id, expenseId, familyId]
  );
  await writeAudit(pool, familyId, user.id, 'expense.deleted', 'expenses', expenseId, {
    description: row.description,
    amountMXN: row.amount_mxn,
    approvalStatus: row.approval_status
  });

  return { success: true, expenseId };
});

app.post('/families/:familyId/expenses/:expenseId/request-receipt', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId, expenseId } = z.object({ familyId: uuidSchema, expenseId: uuidSchema }).parse(request.params);

  await requireUsableEssentialAccess(familyId, user.id);

  const result = await pool.query<{ description: string }>(
    `update expenses set receipt_requested_at = now(), updated_at = now()
     where id = $1 and family_id = $2 and evidence_file_id is null and paid_by_user_id <> $3 and is_private = false
     returning description`,
    [expenseId, familyId, user.id]
  );
  if (result.rowCount === 0) {
    return reply.code(404).send({ error: 'Gasto no encontrado, ya tiene comprobante o es tuyo' });
  }
  await writeAudit(pool, familyId, user.id, 'expense.receipt_requested', 'expenses', expenseId);
  notifyOtherParent(familyId, user.id, {
    title: 'Te piden un comprobante',
    body: result.rows[0].description,
    data: { type: 'expense_receipt_requested', expenseId }
  });

  return { success: true, expenseId };
});

app.post('/families/:familyId/expenses/:expenseId/settle', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId, expenseId } = z.object({ familyId: uuidSchema, expenseId: uuidSchema }).parse(request.params);
  const input = settleExpenseSchema.parse(request.body ?? {});

  await requireUsableEssentialAccess(familyId, user.id);

  const existing = await pool.query(
    `select id, amount_mxn, paid_by_user_id, status, is_private from expenses where id = $1 and family_id = $2`,
    [expenseId, familyId]
  );
  if (existing.rowCount === 0 || isForeignPrivate(existing.rows[0], user.id)) {
    return reply.code(404).send({ error: 'Gasto no encontrado' });
  }
  if (existing.rows[0].is_private === true) {
    return reply.code(400).send({ error: 'Un gasto privado no se liquida' });
  }

  const result = await pool.query(
    `update expenses
     set status = 'settled',
         settled_by_user_id = $1,
         settled_at = now(),
         settlement_evidence_file_id = $2,
         settlement_notes = $3,
         updated_at = now()
     where id = $4 and family_id = $5
     returning id, status`,
    [user.id, input.settlementEvidenceFileId ?? null, input.settlementNotes ?? null, expenseId, familyId]
  );

  await writeAudit(pool, familyId, user.id, 'expense.settled', 'expenses', expenseId);

  return { success: true, expenseId: result.rows[0].id, status: result.rows[0].status };
});

app.post('/families/:familyId/expenses/settle-all', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const input = settleExpenseSchema.parse(request.body ?? {});

  await requireUsableEssentialAccess(familyId, user.id);

  const result = await pool.query(
    `update expenses
     set status = 'settled',
         settled_by_user_id = $1,
         settled_at = now(),
         settlement_evidence_file_id = $2,
         settlement_notes = $3,
         updated_at = now()
     where family_id = $4 and status != 'settled' and deleted_at is null and is_private = false
     returning id`,
    [user.id, input.settlementEvidenceFileId ?? null, input.settlementNotes ?? null, familyId]
  );

  await writeAudit(pool, familyId, user.id, 'expenses.settled_all', 'expenses', familyId);

  return { success: true, settledCount: result.rowCount };
});

app.get('/families/:familyId/diary', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);

  await requireActiveMember(familyId, user.id);

  const result = await pool.query(
    `select d.id, d.author_name, d.content, d.image_url, d.avatar_url, d.created_at, d.media_file_id, f.content_type 
     from diary_posts d
     left join family_files f on d.media_file_id = f.id
     where d.family_id = $1 
     order by d.created_at desc limit 50`,
    [familyId]
  );

  return {
    items: result.rows.map((r) => ({
      id: r.id,
      authorName: r.author_name,
      content: r.content,
      imageUrl: r.image_url,
      avatarUrl: r.avatar_url,
      createdAt: r.created_at,
      mediaFileId: r.media_file_id,
      contentType: r.content_type,
    }))
  };
});

app.post('/families/:familyId/diary', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const input = z.object({
    content: z.string().min(1),
    authorName: z.string().default('Usuario'),
    avatarUrl: z.string().optional(),
    mediaFileId: uuidSchema.optional()
  }).parse(request.body);

  await requireUsableEssentialAccess(familyId, user.id);

  const result = await pool.query<{ id: string }>(
    `insert into diary_posts (family_id, created_by_user_id, author_name, content, avatar_url, media_file_id)
     values ($1, $2, $3, $4, $5, $6)
     returning id`,
    [familyId, user.id, input.authorName, input.content, input.avatarUrl ?? null, input.mediaFileId ?? null]
  );
  
  return { postId: result.rows[0].id };
});

// ─── Módulo Médico ───────────────────────────────────────────────────────────

// GET /families/:familyId/children/:childId/medical  → resumen completo
app.get('/families/:familyId/children/:childId/medical', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const { childId } = z.object({ childId: uuidSchema }).parse(request.params);

  await requireActiveMember(familyId, user.id);
  await requireActiveChild(familyId, childId);

  const [allergies, vaccines, records, growth] = await Promise.all([
    pool.query(
      `select id, name, notes, severity, created_at from medical_allergies
       where family_id = $1 and child_id = $2 order by created_at desc`,
      [familyId, childId]
    ),
    pool.query(
      `select id, vaccine_name, applied_date, next_dose_date, notes, created_at from medical_vaccines
       where family_id = $1 and child_id = $2 order by created_at desc`,
      [familyId, childId]
    ),
    pool.query(
      `select mr.id, mr.record_type, mr.title, mr.description, mr.doctor_name, mr.record_date, mr.created_at,
              mr.attachment_file_id, ff.display_name as attachment_file_name
       from medical_records mr
       left join family_files ff on ff.id = mr.attachment_file_id
       where mr.family_id = $1 and mr.child_id = $2 order by record_date desc`,
      [familyId, childId]
    ),
    pool.query(
      `select id, family_id, child_id,
              to_char(measurement_date, 'YYYY-MM-DD') as measurement_date,
              height_cm::float as height_cm,
              weight_kg::float as weight_kg,
              head_circumference_cm::float as head_circumference_cm,
              notes, created_at
       from child_growth_metrics
       where family_id = $1 and child_id = $2
       order by measurement_date desc, created_at desc`,
      [familyId, childId]
    )
  ]);

  return {
    allergies: allergies.rows,
    vaccines: vaccines.rows,
    records: records.rows,
    growth: growth.rows
  };
});

// POST /families/:familyId/children/:childId/medical/allergies
app.post('/families/:familyId/children/:childId/medical/allergies', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const { childId } = z.object({ childId: uuidSchema }).parse(request.params);
  const input = z.object({
    name: z.string().trim().min(1).max(120),
    notes: z.string().trim().max(300).optional(),
    severity: z.enum(['leve', 'moderada', 'grave']).default('leve')
  }).parse(request.body);

  await requireUsableEssentialAccess(familyId, user.id);
  await requireActiveChild(familyId, childId);

  const result = await pool.query<{ id: string }>(
    `insert into medical_allergies (family_id, child_id, name, notes, severity, created_by_user_id)
     values ($1, $2, $3, $4, $5, $6) returning id`,
    [familyId, childId, input.name, input.notes ?? null, input.severity, user.id]
  );
  await writeAudit(pool, familyId, user.id, 'medical.allergy.created', 'medical_allergies', result.rows[0].id, {
    childId,
    name: input.name
  });
  return { allergyId: result.rows[0].id };
});

// POST /families/:familyId/children/:childId/medical/vaccines
app.post('/families/:familyId/children/:childId/medical/vaccines', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const { childId } = z.object({ childId: uuidSchema }).parse(request.params);
  const input = z.object({
    vaccineName: z.string().trim().min(1).max(120),
    appliedDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
    nextDoseDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
    notes: z.string().trim().max(300).optional()
  }).parse(request.body);

  await requireUsableEssentialAccess(familyId, user.id);
  await requireActiveChild(familyId, childId);

  const result = await pool.query<{ id: string }>(
    `insert into medical_vaccines (family_id, child_id, vaccine_name, applied_date, next_dose_date, notes, created_by_user_id)
     values ($1, $2, $3, $4, $5, $6, $7) returning id`,
    [familyId, childId, input.vaccineName, input.appliedDate ?? null, input.nextDoseDate ?? null, input.notes ?? null, user.id]
  );
  await writeAudit(pool, familyId, user.id, 'medical.vaccine.created', 'medical_vaccines', result.rows[0].id, {
    childId,
    vaccineName: input.vaccineName
  });
  return { vaccineId: result.rows[0].id };
});

// POST /families/:familyId/children/:childId/medical/records
app.post('/families/:familyId/children/:childId/medical/records', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const { childId } = z.object({ childId: uuidSchema }).parse(request.params);
  const input = z.object({
    recordType: z.enum(['receta', 'cita', 'diagnostico', 'otro']).default('otro'),
    title: z.string().trim().min(1).max(160),
    description: z.string().trim().max(500).optional(),
    doctorName: z.string().trim().max(120).optional(),
    recordDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
    attachmentFileId: uuidSchema.optional()
  }).parse(request.body);

  await requireUsableEssentialAccess(familyId, user.id);
  await requireActiveChild(familyId, childId);

  const result = await pool.query<{ id: string }>(
    `insert into medical_records (family_id, child_id, record_type, title, description, doctor_name, record_date, attachment_file_id, created_by_user_id)
     values ($1, $2, $3, $4, $5, $6, $7, $8, $9) returning id`,
    [familyId, childId, input.recordType, input.title, input.description ?? null, input.doctorName ?? null, input.recordDate, input.attachmentFileId ?? null, user.id]
  );
  await writeAudit(pool, familyId, user.id, 'medical.record.created', 'medical_records', result.rows[0].id, {
    childId,
    title: input.title,
    hasAttachment: Boolean(input.attachmentFileId)
  });
  return { recordId: result.rows[0].id };
});

// POST /families/:familyId/children/:childId/medical/growth
app.post('/families/:familyId/children/:childId/medical/growth', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const { childId } = z.object({ childId: uuidSchema }).parse(request.params);
  const input = z.object({
    measurementDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
    heightCm: z.number().positive().max(250).optional(),
    weightKg: z.number().positive().max(200).optional(),
    headCircumferenceCm: z.number().positive().max(100).optional(),
    notes: z.string().trim().max(500).optional()
  }).refine((d) => d.heightCm !== undefined || d.weightKg !== undefined, {
    message: 'Debe ingresar al menos peso o estatura'
  }).parse(request.body);

  await requireUsableEssentialAccess(familyId, user.id);
  await requireActiveChild(familyId, childId);

  const result = await pool.query<{ id: string }>(
    `insert into child_growth_metrics
       (family_id, child_id, measurement_date, height_cm, weight_kg, head_circumference_cm, notes, created_by_user_id)
     values ($1, $2, $3, $4, $5, $6, $7, $8)
     returning id`,
    [
      familyId,
      childId,
      input.measurementDate,
      input.heightCm ?? null,
      input.weightKg ?? null,
      input.headCircumferenceCm ?? null,
      input.notes ?? null,
      user.id
    ]
  );

  await writeAudit(pool, familyId, user.id, 'medical.growth.created', 'child_growth_metrics', result.rows[0].id, {
    childId,
    heightCm: input.heightCm,
    weightKg: input.weightKg
  });

  return reply.code(201).send({ growthId: result.rows[0].id });
});

// DELETE genérico para entradas médicas
app.delete('/families/:familyId/children/:childId/medical/:section/:entryId', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const params = z.object({ childId: uuidSchema, section: z.enum(['allergies', 'vaccines', 'records', 'growth']), entryId: uuidSchema }).parse(request.params);

  await requireUsableEssentialAccess(familyId, user.id);

  const tableMap = { allergies: 'medical_allergies', vaccines: 'medical_vaccines', records: 'medical_records', growth: 'child_growth_metrics' } as const;
  const table = tableMap[params.section];

  if (params.section === 'allergies') {
    await pool.query('delete from medical_allergies where id = $1 and family_id = $2', [params.entryId, familyId]);
  } else if (params.section === 'vaccines') {
    await pool.query('delete from medical_vaccines where id = $1 and family_id = $2', [params.entryId, familyId]);
  } else if (params.section === 'growth') {
    await pool.query('delete from child_growth_metrics where id = $1 and family_id = $2', [params.entryId, familyId]);
  } else {
    await pool.query('delete from medical_records where id = $1 and family_id = $2', [params.entryId, familyId]);
  }

  await writeAudit(pool, familyId, user.id, `medical.${params.section}.deleted`, table, params.entryId, {
    childId: params.childId
  });
  return reply.code(204).send();
});

// ─── Módulo Escolar ──────────────────────────────────────────────────────────

app.get('/families/:familyId/children/:childId/school', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const { childId } = z.object({ childId: uuidSchema }).parse(request.params);

  await requireActiveMember(familyId, user.id);
  await requireActiveChild(familyId, childId);

  const result = await pool.query(
    `select sa.id, sa.category, sa.title, sa.description, sa.event_date, sa.amount_mxn, sa.status, sa.created_at,
            sa.created_by_user_id, u.display_name as creator_name,
            sa.attachment_file_id, ff.display_name as attachment_file_name
     from school_announcements sa
     left join users u on u.id = sa.created_by_user_id
     left join family_files ff on ff.id = sa.attachment_file_id
     where sa.family_id = $1 and sa.child_id = $2 order by sa.created_at desc`,
    [familyId, childId]
  );
  return { items: result.rows };
});

app.post('/families/:familyId/children/:childId/school', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const { childId } = z.object({ childId: uuidSchema }).parse(request.params);
  const input = z.object({
    category: z.enum(['circular', 'calificacion', 'pago', 'otro']).default('otro'),
    title: z.string().trim().min(1).max(160),
    description: z.string().trim().max(500).optional(),
    eventDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
    amountMxn: z.number().positive().optional(),
    status: z.enum(['pendiente', 'pagado', 'visto']).default('pendiente'),
    attachmentFileId: uuidSchema.optional(),
  }).parse(request.body);

  await requireUsableEssentialAccess(familyId, user.id);
  await requireActiveChild(familyId, childId);

  const result = await pool.query<{ id: string }>(
    `insert into school_announcements (family_id, child_id, category, title, description, event_date, amount_mxn, status, attachment_file_id, created_by_user_id)
     values ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10) returning id`,
    [familyId, childId, input.category, input.title, input.description ?? null, input.eventDate ?? null, input.amountMxn ?? null, input.status, input.attachmentFileId ?? null, user.id]
  );
  await writeAudit(pool, familyId, user.id, 'school.item.created', 'school_announcements', result.rows[0].id, {
    childId,
    title: input.title,
    hasAttachment: Boolean(input.attachmentFileId)
  });
  return { itemId: result.rows[0].id };
});

app.patch('/families/:familyId/children/:childId/school/:itemId/status', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const params = z.object({ childId: uuidSchema, itemId: uuidSchema }).parse(request.params);
  const { status } = z.object({ status: z.enum(['pendiente', 'pagado', 'visto']) }).parse(request.body);

  await requireUsableEssentialAccess(familyId, user.id);
  await pool.query(`update school_announcements set status = $1 where id = $2 and family_id = $3`, [status, params.itemId, familyId]);
  await writeAudit(pool, familyId, user.id, 'school.item.status_updated', 'school_announcements', params.itemId, {
    childId: params.childId,
    status
  });
  return { ok: true };
});

app.delete('/families/:familyId/children/:childId/school/:itemId', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const params = z.object({ childId: uuidSchema, itemId: uuidSchema }).parse(request.params);

  await requireUsableEssentialAccess(familyId, user.id);
  await pool.query(`delete from school_announcements where id = $1 and family_id = $2`, [params.itemId, familyId]);
  await writeAudit(pool, familyId, user.id, 'school.item.deleted', 'school_announcements', params.itemId, {
    childId: params.childId
  });
  return reply.code(204).send();
});

// ─── Módulo Documentos Legales ───────────────────────────────────────────────

app.get('/families/:familyId/legal', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);

  await requireActiveMember(familyId, user.id);

  const result = await pool.query(
    `select ld.id, ld.doc_type, ld.title, ld.description, ld.expiry_date, ld.file_url, ld.created_at,
            ld.attachment_file_id, ff.display_name as attachment_file_name, c.display_name as child_name
     from legal_documents ld
     left join family_files ff on ff.id = ld.attachment_file_id
     left join children c on c.id = ld.child_id
     where ld.family_id = $1 order by ld.created_at desc`,
    [familyId]
  );
  return { items: result.rows };
});

app.post('/families/:familyId/legal', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const input = z.object({
    docType: z.enum(['acta_nacimiento', 'pasaporte', 'seguro', 'convenio', 'otro']).default('otro'),
    title: z.string().trim().min(1).max(160),
    description: z.string().trim().max(500).optional(),
    expiryDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
    childId: uuidSchema.optional(),
    attachmentFileId: uuidSchema.optional(),
  }).parse(request.body);

  await requireUsableEssentialAccess(familyId, user.id);

  const result = await pool.query<{ id: string }>(
    `insert into legal_documents (family_id, child_id, doc_type, title, description, expiry_date, attachment_file_id, created_by_user_id)
     values ($1, $2, $3, $4, $5, $6, $7, $8) returning id`,
    [familyId, input.childId ?? null, input.docType, input.title, input.description ?? null, input.expiryDate ?? null, input.attachmentFileId ?? null, user.id]
  );
  await writeAudit(pool, familyId, user.id, 'legal.document.created', 'legal_documents', result.rows[0].id, {
    childId: input.childId ?? null,
    title: input.title,
    hasAttachment: Boolean(input.attachmentFileId)
  });
  return { docId: result.rows[0].id };
});

app.delete('/families/:familyId/legal/:docId', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const { docId } = z.object({ docId: uuidSchema }).parse(request.params);

  await requireUsableEssentialAccess(familyId, user.id);
  await pool.query(`delete from legal_documents where id = $1 and family_id = $2`, [docId, familyId]);
  await writeAudit(pool, familyId, user.id, 'legal.document.deleted', 'legal_documents', docId);
  return reply.code(204).send();
});

// ─── Balance Real de Gastos ──────────────────────────────────────────────────

app.get('/families/:familyId/core/expenses/balance', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);

  await requireActiveMember(familyId, user.id);

  const result = await pool.query(
    `select
       coalesce(sum(amount_mxn) filter (where paid_by_user_id = $2 and status != 'settled'), 0) as i_paid,
       coalesce(sum(amount_mxn) filter (where paid_by_user_id != $2 and status != 'settled'), 0) as other_paid,
       coalesce(sum(round(amount_mxn * 100) - floor(round(amount_mxn * 100) * split_pct_a / 100)) filter (where paid_by_user_id = $2 and status != 'settled'), 0) / 100 as owed_to_me,
       coalesce(sum(round(amount_mxn * 100) - floor(round(amount_mxn * 100) * split_pct_a / 100)) filter (where paid_by_user_id != $2 and status != 'settled'), 0) / 100 as owed_by_me,
       coalesce(sum(amount_mxn) filter (where status = 'settled'), 0) as total_settled,
       count(*) filter (where status != 'settled') as pending_count,
       count(*) filter (where status = 'settled') as settled_count,
       count(*) as total_count
     from expenses
     where family_id = $1 and is_private = false and approval_status not in ('rejected', 'suggested') and deleted_at is null`,
    [familyId, user.id]
  );
  const row = result.rows[0];
  const iPaid = parseFloat(row.i_paid);
  const otherPaid = parseFloat(row.other_paid);
  // Cada gasto se reparte con su split_pct_a (porcentaje de quien pago); el otro debe el resto.
  const net = Math.round((parseFloat(row.owed_to_me) - parseFloat(row.owed_by_me)) * 100) / 100;
  return {
    iPaid,
    otherPaid,
    total: iPaid + otherPaid,
    iOwe: Math.max(0, -net),
    theyOwe: Math.max(0, net),
    totalCount: parseInt(row.total_count),
    pendingCount: parseInt(row.pending_count),
    settledCount: parseInt(row.settled_count),
    totalSettled: parseFloat(row.total_settled),
  };
});

// ─── Reporte Formal / Legal de Gastos ────────────────────────────────────────

app.get('/families/:familyId/reports/expenses', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);

  await requireActiveMember(familyId, user.id);

  const [familyRes, expensesRes, membersRes] = await Promise.all([
    pool.query(`select id, name, created_at from families where id = $1`, [familyId]),
    pool.query(
      `select e.id, e.description, e.amount_mxn, e.status, e.created_at,
              e.settled_at, e.settlement_notes,
              u.display_name as paid_by_name,
              su.display_name as settled_by_name,
              c.display_name as child_name,
              ff.display_name as evidence_file_name
       from expenses e
       join users u on u.id = e.paid_by_user_id
       left join users su on su.id = e.settled_by_user_id
       left join children c on c.id = e.child_id
       left join family_files ff on ff.id = e.evidence_file_id
       where e.family_id = $1 and e.deleted_at is null and e.is_private = false
       order by e.created_at desc`,
      [familyId]
    ),
    pool.query(
      `select u.id, u.display_name, fm.role
       from family_members fm
       join users u on u.id = fm.user_id
       where fm.family_id = $1 and fm.is_active = true`,
      [familyId]
    )
  ]);

  const family = familyRes.rows[0];
  const expenses = expensesRes.rows;
  const members = membersRes.rows;

  let totalExpenses = 0;
  let totalSettled = 0;
  let totalPending = 0;

  for (const exp of expenses) {
    const amt = parseFloat(exp.amount_mxn);
    totalExpenses += amt;
    if (exp.status === 'settled') {
      totalSettled += amt;
    } else {
      totalPending += amt;
    }
  }

  const generatedAt = new Date().toISOString();
  const reportFolio = `CP-EXP-${familyId.slice(0, 8).toUpperCase()}-${Date.now().toString(36).toUpperCase()}`;

  return {
    reportFolio,
    generatedAt,
    generatedBy: user.displayName,
    family: {
      id: family?.id,
      name: family?.name || 'Espacio Familiar',
    },
    members: members.map((m: any) => ({
      name: m.display_name,
      role: m.role
    })),
    summary: {
      totalExpenses,
      totalSettled,
      totalPending,
      expenseCount: expenses.length,
      settledCount: expenses.filter((e: any) => e.status === 'settled').length,
      pendingCount: expenses.filter((e: any) => e.status !== 'settled').length,
    },
    expenses: expenses.map((e: any) => ({
      id: e.id,
      description: e.description,
      amountMXN: parseFloat(e.amount_mxn),
      childName: e.child_name || 'General',
      paidByName: e.paid_by_name,
      status: e.status,
      createdAt: e.created_at.toISOString(),
      settledAt: e.settled_at ? e.settled_at.toISOString() : null,
      settledByName: e.settled_by_name || null,
      settlementNotes: e.settlement_notes || null,
      evidenceFileName: e.evidence_file_name || null,
    })),
    legalNotice: 'Documento informativo generado por CoParenting MX para fines de apoyo, transparencia y conciliación voluntaria entre progenitores. No tiene validez oficial por ley ni sustituye resoluciones judiciales o convenios legalmente ratificados. Contiene el historial de registros asentados de buena fe por las partes para su mutua consulta.'
  };
});

// ─── Expediente cronológico para abogado o mediador (solo Plus) ──────────────

const dossierQuerySchema = z.object({
  from: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
  to: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
  includeChat: z.enum(['true', 'false']).default('true')
});

const dossierChatLimit = 5000;
const dossierAuditLimit = 2000;

app.get('/families/:familyId/reports/dossier', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const query = dossierQuerySchema.parse(request.query ?? {});

  await requireUsablePlusAccess(familyId, user.id);

  const from = query.from ?? '1970-01-01';
  const to = query.to ?? '2999-12-31';
  const includeChat = query.includeChat === 'true';
  const range = [familyId, from, to];

  const [familyRes, membersRes, expensesRes, agreementsRes, eventsRes, chatRes, auditRes] = await Promise.all([
    pool.query(`select id, name from families where id = $1`, [familyId]),
    pool.query(
      `select u.display_name, fm.role
       from family_members fm
       join users u on u.id = fm.user_id
       where fm.family_id = $1 and fm.is_active = true`,
      [familyId]
    ),
    pool.query(
      `select e.id, e.description, e.amount_mxn, e.status, e.created_at, e.settled_at, e.settlement_notes,
              u.display_name as paid_by_name, su.display_name as settled_by_name,
              c.display_name as child_name, ff.display_name as evidence_file_name
       from expenses e
       join users u on u.id = e.paid_by_user_id
       left join users su on su.id = e.settled_by_user_id
       left join children c on c.id = e.child_id
       left join family_files ff on ff.id = e.evidence_file_id
       where e.family_id = $1 and e.deleted_at is null and e.is_private = false and e.created_at >= $2::date and e.created_at < ($3::date + interval '1 day')
       order by e.created_at asc`,
      range
    ),
    pool.query(
      `select a.id, a.type, a.title, a.description, a.status, a.created_at, a.updated_at,
              cu.display_name as created_by_name, au.display_name as assigned_to_name,
              c.display_name as child_name
       from agreement_requests a
       join users cu on cu.id = a.created_by_user_id
       join users au on au.id = a.assigned_to_user_id
       left join children c on c.id = a.child_id
       where a.family_id = $1 and a.created_at >= $2::date and a.created_at < ($3::date + interval '1 day')
       order by a.created_at asc`,
      range
    ),
    pool.query(
      `select e.id, e.title, e.event_date, e.event_time, e.location, e.status, e.created_at,
              u.display_name as created_by_name, c.display_name as child_name
       from events e
       join users u on u.id = e.created_by_user_id
       left join children c on c.id = e.child_id
       where e.family_id = $1 and e.event_date >= $2::date and e.event_date <= $3::date
       order by e.event_date asc, e.event_time asc nulls last`,
      range
    ),
    includeChat
      ? pool.query(
          `select cm.created_at, cm.content, u.display_name as sender_name
           from chat_messages cm
           join users u on u.id = cm.sender_user_id
           where cm.family_id = $1 and cm.created_at >= $2::date and cm.created_at < ($3::date + interval '1 day')
           order by cm.created_at asc
           limit ${dossierChatLimit}`,
          range
        )
      : Promise.resolve({ rows: [] as any[] }),
    pool.query(
      `select ae.created_at, ae.action, ae.resource_type, u.display_name as actor_name
       from audit_entries ae
       join users u on u.id = ae.actor_user_id
       where ae.family_id = $1 and ae.created_at >= $2::date and ae.created_at < ($3::date + interval '1 day')
       order by ae.created_at asc
       limit ${dossierAuditLimit}`,
      range
    )
  ]);

  const iso = (value: unknown) => (value instanceof Date ? value.toISOString() : (value ? String(value) : null));

  const expenses = expensesRes.rows.map((e: any) => ({
    id: String(e.id),
    description: String(e.description),
    amountMXN: parseFloat(e.amount_mxn),
    childName: e.child_name || 'General',
    paidByName: String(e.paid_by_name),
    status: String(e.status),
    createdAt: iso(e.created_at),
    settledAt: iso(e.settled_at),
    settledByName: e.settled_by_name || null,
    settlementNotes: e.settlement_notes || null,
    evidenceFileName: e.evidence_file_name || null
  }));
  const agreements = agreementsRes.rows.map((a: any) => ({
    id: String(a.id),
    type: String(a.type),
    title: String(a.title),
    description: String(a.description),
    status: String(a.status),
    childName: a.child_name || 'General',
    createdByName: String(a.created_by_name),
    assignedToName: String(a.assigned_to_name),
    createdAt: iso(a.created_at),
    updatedAt: iso(a.updated_at)
  }));
  const events = eventsRes.rows.map((e: any) => ({
    id: String(e.id),
    title: String(e.title),
    date: e.event_date instanceof Date ? e.event_date.toISOString().slice(0, 10) : String(e.event_date),
    time: e.event_time ?? null,
    location: e.location ?? null,
    status: String(e.status),
    childName: e.child_name || 'General',
    createdByName: String(e.created_by_name),
    createdAt: iso(e.created_at)
  }));
  const messages = chatRes.rows.map((m: any) => ({
    at: iso(m.created_at),
    senderName: String(m.sender_name),
    content: String(m.content)
  }));
  const activity = auditRes.rows.map((a: any) => ({
    at: iso(a.created_at),
    actorName: String(a.actor_name),
    action: String(a.action),
    resourceType: String(a.resource_type)
  }));

  const sections = { expenses, agreements, events, messages, activity };
  const integrityHash = createHash('sha256').update(JSON.stringify(sections)).digest('hex');

  const totalExpenses = expenses.reduce((sum, e) => sum + e.amountMXN, 0);
  const totalSettled = expenses.filter((e) => e.status === 'settled').reduce((sum, e) => sum + e.amountMXN, 0);

  const generatedAt = new Date().toISOString();
  const folio = `CP-DOS-${familyId.slice(0, 8).toUpperCase()}-${Date.now().toString(36).toUpperCase()}`;

  await writeAudit(pool, familyId, user.id, 'dossier.generated', 'reports', folio);

  return {
    folio,
    generatedAt,
    generatedBy: user.displayName,
    period: { from: query.from ?? null, to: query.to ?? null },
    family: { id: familyRes.rows[0]?.id, name: familyRes.rows[0]?.name || 'Espacio Familiar' },
    members: membersRes.rows.map((m: any) => ({ name: m.display_name, role: m.role })),
    summary: {
      expenseCount: expenses.length,
      totalExpenses,
      totalSettled,
      totalPending: totalExpenses - totalSettled,
      agreementCount: agreements.length,
      eventCount: events.length,
      messageCount: messages.length,
      chatIncluded: includeChat,
      chatTruncated: messages.length >= dossierChatLimit,
      activityTruncated: activity.length >= dossierAuditLimit
    },
    ...sections,
    integrityHash,
    legalNotice:
      'Resumen ordenado de los registros asentados por las partes en CoParenting MX. No tiene validez oficial ni sustituye resoluciones judiciales, convenios ratificados ni asesoría legal. La huella de integridad permite comprobar que el contenido no cambió después de generarse; no certifica que los hechos registrados sean verdaderos.'
  };
});

// ─── Chat P2P ────────────────────────────────────────────────────────────────

app.get('/families/:familyId/chat', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);

  await requireActiveMember(familyId, user.id);

  // Marcar como leídos los que no sean del usuario
  await pool.query(
    `update chat_messages set is_read = true where family_id = $1 and sender_user_id != $2`,
    [familyId, user.id]
  );

  const result = await pool.query(
    `select cm.id, cm.sender_user_id, cm.content, cm.is_read, cm.created_at,
            u.display_name as sender_name
     from chat_messages cm
     join users u on u.id = cm.sender_user_id
     where cm.family_id = $1
     order by cm.created_at asc`,
    [familyId]
  );
  return { messages: result.rows };
});

app.put('/families/:familyId/chat/pinned', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const { messageId } = pinnedBodySchema.parse(request.body);

  await requireManager(familyId, user.id);

  const msg = await pool.query('select 1 from chat_messages where id = $1 and family_id = $2', [messageId, familyId]);
  if (msg.rowCount !== 1) return reply.code(404).send({ error: 'message_not_found' });

  const upd = await pool.query<{ pinned_at: Date }>(
    `update families set pinned_message_id = $2, pinned_by_user_id = $3, pinned_at = now()
     where id = $1 returning pinned_at`,
    [familyId, messageId, user.id]
  );
  await writeAudit(pool, familyId, user.id, 'chat.pinned', 'chat_messages', messageId);
  notifyOtherParent(familyId, user.id, {
    title: 'Chat familiar',
    body: 'Se actualizó el mensaje fijado.',
    data: { type: 'chat_pinned', familyId }
  });
  return { pinned: true, messageId, pinnedAt: safeIsoString(upd.rows[0]?.pinned_at) };
});

app.delete('/families/:familyId/chat/pinned', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);

  await requireManager(familyId, user.id);

  const prev = await pool.query<{ pinned_message_id: string | null }>(
    'select pinned_message_id from families where id = $1', [familyId]
  );
  const prevId = prev.rows[0]?.pinned_message_id;
  if (prevId) {
    await pool.query(
      'update families set pinned_message_id = null, pinned_by_user_id = null, pinned_at = null where id = $1',
      [familyId]
    );
    await writeAudit(pool, familyId, user.id, 'chat.unpinned', 'chat_messages', prevId);
  }
  return { pinned: false };
});

app.get('/families/:familyId/chat/unread', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);

  await requireActiveMember(familyId, user.id);

  // Solo lectura: no marca como leidos (eso lo hace GET /chat al abrir la conversacion).
  const result = await pool.query<{ count: string; last_at: Date | null; sender_name: string | null }>(
    `select count(*)::text as count, max(cm.created_at) as last_at,
            (array_agg(u.display_name order by cm.created_at desc))[1] as sender_name
     from chat_messages cm
     join users u on u.id = cm.sender_user_id
     where cm.family_id = $1 and cm.sender_user_id != $2 and cm.is_read = false`,
    [familyId, user.id]
  );
  const row = result.rows[0];
  return {
    count: Number(row?.count ?? 0),
    lastAt: row?.last_at ? row.last_at.toISOString() : null,
    senderName: row?.sender_name ?? null
  };
});

app.post('/families/:familyId/chat', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const input = z.object({ content: z.string().trim().min(1) }).parse(request.body);

  await requireActiveMember(familyId, user.id);

  const result = await pool.query<{ id: string, created_at: Date }>(
    `insert into chat_messages (family_id, sender_user_id, content)
     values ($1, $2, $3) returning id, created_at`,
    [familyId, user.id, input.content]
  );
  notifyOtherParent(familyId, user.id, {
    title: 'Nuevo mensaje en el chat familiar',
    body: 'Tienes un mensaje nuevo.',
    data: { type: 'chat_message', familyId }
  });
  return { messageId: result.rows[0].id, createdAt: result.rows[0].created_at };
});

app.post('/families/:familyId/agreements', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const input = createAgreementSchema.parse(request.body);

  await requireUsableEssentialAccess(familyId, user.id);
  await requireActiveChild(familyId, input.childId);
  await requireActiveMember(familyId, input.assignedToUserId);

  const result = await pool.query<{ id: string }>(
    `insert into agreement_requests
      (family_id, child_id, type, title, description, created_by_user_id, assigned_to_user_id)
     values ($1, $2, $3, $4, $5, $6, $7)
     returning id`,
    [familyId, input.childId, input.type, input.title, input.description, user.id, input.assignedToUserId]
  );
  await writeAudit(pool, familyId, user.id, 'agreement.created', 'agreement_requests', result.rows[0].id);

  return {
    agreementId: result.rows[0].id
  };
});

const MAX_ESSENTIAL_MONTHLY_CALLS = env.AI_ESSENTIAL_MONTHLY_CALLS;
const MAX_PLUS_MONTHLY_CALLS = env.AI_PLUS_MONTHLY_CALLS;
const MAX_PLUS_TRIAL_CALLS = env.AI_PLUS_TRIAL_CALLS;

app.post('/families/:familyId/ai/chat', {
  config: { rateLimit: { max: 10, timeWindow: '1 minute' } },
  preHandler: requireAuth
}, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const input = aiChatSchema.parse(request.body);

  if (!env.AI_FEATURE_ENABLED) {
    throw app.httpErrors.serviceUnavailable('ai_feature_disabled');
  }

  const aiAccess = await requireUsableAiAccess(familyId, user.id);

  if (!env.GROQ_API_KEY && !env.GEMINI_API_KEY) {
    throw app.httpErrors.serviceUnavailable('ai_provider_not_configured');
  }

  const reservation = await reserveAiCall(familyId, aiAccess);

  const userMessages = input.messages.map((message) => ({
    role: message.role,
    content: message.content
  }));

  const aiMessages = [
    { role: 'system' as const, content: buildAgreementAiSystemPrompt() },
    ...userMessages
  ];

  const geminiMessages = [
    { role: 'system' as const, content: buildAgreementAiGeminiSystemPrompt() },
    ...userMessages
  ];

  let aiResult;
  try {
    aiResult = await executeAiChatWithFallback({
      endpoint: 'ai.chat',
      messages: aiMessages,
      geminiMessages,
      temperature: 0.5,
      maxTokens: 500,
      geminiStructuredOutput: {
        responseFormat: aiChatResponseFormat,
        schema: aiChatGeminiResponseSchema,
        correctionPrompt:
          'Tu respuesta anterior no cumplió con el formato JSON requerido. Responde ÚNICAMENTE con un objeto JSON válido con las claves exactas {"message": string, "eventProposal": null | {"title": string, "date": "YYYY-MM-DD", "time": "HH:MM" | null, "location": string | null}}, sin texto adicional ni markdown.'
      },
      config: getAiProviderConfig(),
      logger: request.log
    });
  } catch (error) {
    await releaseAiCall(familyId, reservation);
    if (error instanceof AiProviderError) {
      request.log.error(
        {
          endpoint: 'ai.chat',
          provider: error.provider,
          reason: error.reason,
          statusCode: error.statusCode,
          attempts: error.attempts,
          groqFailureReason: error.groqFailureReason
        },
        'Fallo controlado al consultar proveedores de IA en ai.chat'
      );
      const mapped = mapAiErrorToHttpResponse(error);
      return reply.code(mapped.statusCode).send(mapped.body);
    }
    throw error;
  }

  // Extraer propuesta de evento manteniendo idéntico el contrato de salida al cliente
  let eventProposal: { title: string; date: string; time: string | null; location: string | null } | null = null;
  let assistantMessage = aiResult.content;

  if (aiResult.provider === 'gemini' && aiResult.parsed) {
    assistantMessage = aiResult.parsed.message.replace(/\n?\[EVENTO:\{[^\]]+\}]/g, '').trim();
    if (aiResult.parsed.eventProposal) {
      const proposal = aiResult.parsed.eventProposal;
      eventProposal = {
        title: String(proposal.title),
        date: String(proposal.date),
        time: proposal.time && proposal.time !== 'null' ? String(proposal.time) : null,
        location: proposal.location && proposal.location !== 'null' ? String(proposal.location) : null
      };
    }
  } else {
    const eventoMatch = aiResult.content.match(/\[EVENTO:(\{[^\]]+\})]/);
    if (eventoMatch) {
      try {
        const parsed = JSON.parse(eventoMatch[1]);
        if (parsed.titulo && parsed.fecha) {
          eventProposal = {
            title: String(parsed.titulo),
            date: String(parsed.fecha),
            time: parsed.hora && parsed.hora !== 'null' ? String(parsed.hora) : null,
            location: parsed.lugar && parsed.lugar !== 'null' ? String(parsed.lugar) : null
          };
        }
      } catch (_) { /* ignorar si el JSON es invalido */ }
      // Limpiar el bloque de la respuesta visible
      assistantMessage = aiResult.content.replace(/\n?\[EVENTO:\{[^\]]+\}]/g, '').trim();
    }
  }

  await writeAudit(pool, familyId, user.id, 'ai.chat.used', 'families', familyId, {
    childId: input.childId ?? null,
    messageCount: input.messages.length,
    model: aiResult.model
  });

  const newRemaining = aiAccess.isUnlimited
    ? null
    : Math.max(0, aiAccess.remainingCalls - 1);

  return {
    message: assistantMessage,
    eventProposal,
    aiUsage: {
      isUnlimited: aiAccess.isUnlimited,
      remaining: newRemaining,
      maxCalls: aiAccess.maxCalls,
      plan: aiAccess.plan,
      isTrial: aiAccess.isTrial
    },
    model: aiResult.model,
    usage: {
      completionTokens: aiResult.usage?.completion_tokens ?? null,
      promptTokens: aiResult.usage?.prompt_tokens ?? null,
      totalTokens: aiResult.usage?.total_tokens ?? null
    }
  };
});

app.post('/families/:familyId/ai/tone-check', {
  config: { rateLimit: { max: 20, timeWindow: '1 minute' } },
  preHandler: requireAuth
}, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  await requireActiveMember(familyId, user.id);
  const input = toneCheckSchema.parse(request.body);

  if (!env.AI_FEATURE_ENABLED) {
    throw app.httpErrors.serviceUnavailable('ai_feature_disabled');
  }

  // Google Natural Language API: análisis de sentimiento nativo sin consumir cuota del usuario.
  // Cuando está configurado, el tone-check es gratuito y más rápido que el path LLM.
  if (env.GOOGLE_NL_API_KEY) {
    try {
      const nlRes = await fetch(
        `https://language.googleapis.com/v1/documents:analyzeSentiment?key=${env.GOOGLE_NL_API_KEY}`,
        {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            document: { type: 'PLAIN_TEXT', language: 'es', content: input.message },
            encodingType: 'UTF8'
          }),
          signal: AbortSignal.timeout(5000)
        }
      );
      if (nlRes.ok) {
        const nlData = await nlRes.json() as { documentSentiment: { score: number; magnitude: number } };
        const { score, magnitude } = nlData.documentSentiment;
        let tone: 'constructive' | 'neutral' | 'tense' | 'aggressive';
        let risk: 'low' | 'medium' | 'high';
        let suggestion: string | null = null;
        if (score < -0.4) {
          tone = 'aggressive'; risk = 'high';
          suggestion = 'Intenta expresar lo que necesitas sin ataques. Ej: "Necesito que resolvamos esto con calma."';
        } else if (score < -0.1 || magnitude > 2.5) {
          tone = 'tense'; risk = 'medium';
          suggestion = 'El mensaje puede percibirse como tenso. Considera iniciar con un reconocimiento antes de tu punto.';
        } else if (score > 0.3) {
          tone = 'constructive'; risk = 'low';
        } else {
          tone = 'neutral'; risk = 'low';
        }
        return { tone, risk, suggestion };
      }
      request.log.warn({ status: nlRes.status }, 'Google NL API tone-check failed; cayendo a LLM');
    } catch (nlError) {
      request.log.warn(
        { errorName: nlError instanceof Error ? nlError.name : 'UnknownError' },
        'Google NL API no disponible para tone-check; cayendo a LLM'
      );
    }
  }

  const aiAccess = await requireUsableAiAccess(familyId, user.id);

  if (!env.GROQ_API_KEY && !env.GEMINI_API_KEY) {
    throw app.httpErrors.serviceUnavailable('ai_provider_not_configured');
  }

  const reservation = await reserveAiCall(familyId, aiAccess);

  const toneSystemPrompt = [
    'Eres un analizador de tono para mensajes de co-padres.',
    'Tu tarea es analizar el tono emocional del mensaje y responder ÚNICAMENTE con JSON válido, sin texto adicional.',
    'Clasifica el tono en una de estas categorías: "constructive" (constructivo y positivo), "neutral" (informativo sin carga emocional), "tense" (tenso o potencialmente conflictivo), "aggressive" (agresivo, hiriente u hostil).',
    'Clasifica el riesgo: "low" (constructive/neutral), "medium" (tense), "high" (aggressive).',
    'Si el riesgo es medium o high, proporciona una sugerencia breve (máximo 100 caracteres) de cómo reformular el mensaje de forma más constructiva.',
    'Formato de respuesta requerido (JSON puro, sin markdown):',
    '{"tone":"neutral","risk":"low","suggestion":null}',
    'Otro ejemplo:',
    '{"tone":"tense","risk":"medium","suggestion":"Podrías decir: Preferiría que habláramos de esto con calma."}'
  ].join('\n');

  const aiMessages = [
    { role: 'system' as const, content: toneSystemPrompt },
    { role: 'user' as const, content: `Analiza el tono de este mensaje:\n"${input.message}"` }
  ];

  let aiResult;
  try {
    aiResult = await executeAiChatWithFallback({
      endpoint: 'ai.tone-check',
      messages: aiMessages,
      temperature: 0.1,
      maxTokens: 150,
      geminiStructuredOutput: {
        responseFormat: toneCheckResponseFormat,
        schema: toneCheckGeminiResponseSchema,
        correctionPrompt:
          'Tu respuesta anterior no cumplió el esquema JSON requerido. Responde ÚNICAMENTE con un objeto JSON válido: {"tone":"constructive"|"neutral"|"tense"|"aggressive","risk":"low"|"medium"|"high","suggestion":string|null}.'
      },
      config: getAiProviderConfig(),
      logger: request.log
    });
  } catch (error) {
    await releaseAiCall(familyId, reservation);
    if (error instanceof AiProviderError) {
      request.log.error(
        {
          endpoint: 'ai.tone-check',
          provider: error.provider,
          reason: error.reason,
          statusCode: error.statusCode,
          attempts: error.attempts,
          groqFailureReason: error.groqFailureReason
        },
        'Fallo controlado al consultar proveedores de IA en tone-check'
      );
      const mapped = mapAiErrorToHttpResponse(error);
      return reply.code(mapped.statusCode).send(mapped.body);
    }
    throw error;
  }

  if (aiResult.provider === 'gemini' && aiResult.parsed) {
    const suggestion =
      typeof aiResult.parsed.suggestion === 'string' && aiResult.parsed.suggestion.trim().length > 0
        ? aiResult.parsed.suggestion.trim().slice(0, 150)
        : null;
    return {
      tone: aiResult.parsed.tone,
      risk: aiResult.parsed.risk,
      suggestion
    };
  }

  let tone: 'constructive' | 'neutral' | 'tense' | 'aggressive' = 'neutral';
  let risk: 'low' | 'medium' | 'high' = 'low';
  let suggestion: string | null = null;

  try {
    const jsonStr = stripMarkdownJsonFences(aiResult.content);
    const parsed = JSON.parse(jsonStr);
    if (['constructive', 'neutral', 'tense', 'aggressive'].includes(parsed.tone)) {
      tone = parsed.tone;
    }
    if (['low', 'medium', 'high'].includes(parsed.risk)) {
      risk = parsed.risk;
    }
    if (typeof parsed.suggestion === 'string' && parsed.suggestion.length > 0) {
      suggestion = parsed.suggestion.slice(0, 150);
    }
  } catch (_) {
    request.log.warn({ endpoint: 'ai.tone-check' }, 'tone-check: AI returned non-JSON; using neutral defaults');
  }

  return { tone, risk, suggestion };
});

app.get('/families/:familyId/ai/status', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  await requireActiveMember(familyId, user.id);

  const subscription = await pool.query<{
    status: string;
    entitlements: string[];
    ai_trial_usage: number | null;
    ai_monthly_usage: number | null;
    ai_usage_period_start: Date | null;
    plan_id: string | null;
    current_period_ends_at: Date | null;
  }>(
    'select status, entitlements, ai_trial_usage, ai_monthly_usage, ai_usage_period_start, plan_id, current_period_ends_at from subscriptions where family_id = $1',
    [familyId]
  );
  const row = subscription.rows[0];
  const entitlements = Array.isArray(row?.entitlements) ? row.entitlements : [];
  const usablePeriod = row?.status === 'active' ||
    ((row?.status === 'trialing' || row?.status === 'canceled') &&
      (row.current_period_ends_at?.getTime?.() ?? 0) > Date.now());
  const hasEssential = usablePeriod && entitlements.includes('essential_access');
  const hasPlus = hasEssential && entitlements.includes('ai_access');
  const isTrial = row?.status === 'trialing' && hasPlus;
  const plan = hasPlus ? 'plus' : hasEssential ? 'essential' : 'free';
  const maxCalls = isTrial ? MAX_PLUS_TRIAL_CALLS : hasPlus ? MAX_PLUS_MONTHLY_CALLS : hasEssential ? MAX_ESSENTIAL_MONTHLY_CALLS : 0;
  const monthStart = new Date();
  monthStart.setUTCDate(1);
  monthStart.setUTCHours(0, 0, 0, 0);
  const monthlyPeriodIsCurrent = row?.ai_usage_period_start != null &&
    new Date(row.ai_usage_period_start).getTime() >= monthStart.getTime();
  const usage = isTrial
    ? Number(row?.ai_trial_usage ?? 0)
    : monthlyPeriodIsCurrent ? Number(row?.ai_monthly_usage ?? 0) : 0;
  const remaining = Math.max(0, maxCalls - usage);

  return {
    isUnlimited: false,
    plan,
    isTrial,
    usage,
    maxCalls,
    remaining,
    hasAccess: maxCalls > 0 && remaining > 0
  };
});

app.post('/families/:familyId/agreements/:agreementId/respond', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const params = agreementParamsSchema.parse(request.params);
  const input = z.object({ status: z.enum(allowedAgreementResponses) }).parse(request.body);

  await requireUsableEssentialAccess(params.familyId, user.id);

  await pool.query(
    `update agreement_requests
     set status = $1, updated_at = now()
     where id = $2 and family_id = $3 and assigned_to_user_id = $4`,
    [input.status, params.agreementId, params.familyId, user.id]
  );
  await writeAudit(pool, params.familyId, user.id, `agreement.${input.status}`, 'agreement_requests', params.agreementId);

  return {
    agreementId: params.agreementId,
    status: input.status
  };
});

app.get('/families/:familyId/files', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);

  await requireActiveMember(familyId, user.id);

  const result = await pool.query(
    `select f.* from family_files f
     where f.family_id = $1
       and ${notForeignPrivateReceipt('f.id', '$2')}
     order by f.created_at desc
     limit 50`,
    [familyId, user.id]
  );

  return {
    files: result.rows.map(mapFamilyFile)
  };
});

app.post('/families/:familyId/files', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  await requireUsableEssentialAccess(familyId, user.id);

  const data = await request.file();

  if (!data) {
    throw app.httpErrors.badRequest('file_required');
  }

  const folder = z.enum(allowedFolders).parse(readMultipartField(data.fields.folder));
  const contentType = data.mimetype || 'application/octet-stream';

  if (!isAllowedContentType(contentType)) {
    throw app.httpErrors.badRequest('unsupported_file_type');
  }

  const bytes = await data.toBuffer();

  if (bytes.length > maxUploadBytes) {
    throw app.httpErrors.badRequest('file_too_large');
  }

  const displayName = sanitizeDisplayName(data.filename || 'archivo-familiar');
  const fileId = randomUuid();
  const storagePath = buildStoragePath(familyId, folder, fileId, displayName);
  const absolutePath = safeUploadPath(storagePath);

  await mkdir(join(env.UPLOAD_ROOT, 'families', familyId, folder), { recursive: true });
  await writeFile(absolutePath, bytes);

  await pool.query(
    `insert into family_files
      (id, family_id, folder, display_name, content_type, size_bytes, storage_path, created_by_user_id)
     values ($1, $2, $3, $4, $5, $6, $7, $8)`,
    [fileId, familyId, folder, displayName, contentType, bytes.length, storagePath, user.id]
  );
  await writeAudit(pool, familyId, user.id, 'file.uploaded', 'family_files', fileId);

  return {
    file: mapFamilyFile({
      id: fileId,
      family_id: familyId,
      folder,
      display_name: displayName,
      content_type: contentType,
      size_bytes: bytes.length,
      storage_path: storagePath,
      created_by_user_id: user.id,
      created_at: new Date()
    })
  };
});

app.get('/families/:familyId/files/:fileId/download', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const params = fileParamsSchema.parse(request.params);

  await requireActiveMember(params.familyId, user.id);

  const result = await pool.query(
    `select f.display_name, f.content_type, f.storage_path from family_files f
     where f.id = $1 and f.family_id = $2
       and ${notForeignPrivateReceipt('f.id', '$3')}`,
    [params.fileId, params.familyId, user.id]
  );
  const row = result.rows[0];

  if (!row) {
    throw app.httpErrors.notFound('file_not_found');
  }

  return reply
    .type(row.content_type)
    .header('content-disposition', `attachment; filename="${basename(row.display_name)}"`)
    .send(createReadStream(safeUploadPath(row.storage_path)));
});

app.get('/families/:familyId/activity', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);

  await requireActiveMember(familyId, user.id);

  const result = await pool.query(
    `select ae.id, ae.action, ae.resource_type, ae.resource_id, ae.metadata, ae.created_at,
            u.display_name as actor_name
     from audit_entries ae
     join users u on u.id = ae.actor_user_id
     where ae.family_id = $1
       and not exists (
         select 1 from expenses x
         where ae.resource_type = 'expenses' and x.id::text = ae.resource_id::text
           and x.is_private and x.paid_by_user_id <> $2
       )
     order by ae.created_at desc
     limit 50`,
    [familyId, user.id]
  );

  return {
    items: result.rows.map((row) => ({
      id: String(row.id),
      action: String(row.action),
      resourceType: String(row.resource_type),
      resourceId: String(row.resource_id),
      metadata: row.metadata ?? {},
      createdAt: row.created_at instanceof Date ? row.created_at.toISOString() : (row.created_at ? String(row.created_at) : null),
      actorName: String(row.actor_name ?? 'Miembro')
    }))
  };
});

app.post('/privacy/account-deletion', { preHandler: requireAuth }, async (request) => {
  return createPrivacyRequest(request, 'account_deletion');
});

app.post('/privacy/data-export', { preHandler: requireAuth }, async (request) => {
  return createPrivacyRequest(request, 'data_export');
});

app.get('/privacy/requests', { preHandler: requireAuth }, async (request) => {
  const user = request.user!;
  const result = await pool.query(
    `select id, status, type from privacy_requests
     where user_id = $1
     order by created_at desc`,
    [user.id]
  );

  return {
    requests: result.rows.map((row) => ({
      requestId: row.id,
      status: row.status,
      type: row.type
    }))
  };
});

app.post('/webhooks/revenuecat', { preHandler: systemContext }, async (request, reply) => {
  const authHeader = request.headers.authorization;
  const expectedSecret = env.REVENUECAT_WEBHOOK_AUTH_HEADER;
  const isAuthorized = Boolean(
    authHeader &&
    Buffer.from(authHeader, 'utf8').length === Buffer.from(expectedSecret, 'utf8').length &&
    timingSafeEqual(Buffer.from(authHeader, 'utf8'), Buffer.from(expectedSecret, 'utf8'))
  );

  if (!isAuthorized) {
    return reply.code(401).send({ error: 'unauthorized' });
  }

  const input = revenueCatWebhookSchema.parse(request.body);
  const event = input.event;
  const familyId = event.subscriber_attributes?.coparenting_family_id?.value ?? event.app_user_id;
  const purchaserUserId = event.subscriber_attributes?.coparenting_purchaser_uid?.value ?? null;

  const parsedFamilyId = uuidSchema.safeParse(familyId);
  if (!parsedFamilyId.success) {
    return reply.code(400).send({ error: 'invalid_family_id' });
  }
  const validatedFamilyId = parsedFamilyId.data;

  const family = await pool.query('select id from families where id = $1', [validatedFamilyId]);
  if (family.rowCount !== 1) {
    return reply.code(404).send({ error: 'family_not_found' });
  }

  const activeMemberIds = await pool.query(
    'select user_id from family_members where family_id = $1 and is_active = true',
    [validatedFamilyId]
  );
  const payerUserId = activeMemberIds.rows.some((row) => row.user_id === purchaserUserId)
    ? purchaserUserId
    : null;

  await pool.query(
    `insert into subscriptions
      (family_id, payer_user_id, plan_id, status, store, current_period_ends_at, entitlements,
       revenuecat_event_type, revenuecat_product_id, revenuecat_event_id,
       revenuecat_event_timestamp_ms, updated_at)
     values ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, now())
     on conflict (family_id) do update set
       payer_user_id = coalesce(excluded.payer_user_id, subscriptions.payer_user_id),
       plan_id = excluded.plan_id,
       status = excluded.status,
       store = excluded.store,
       current_period_ends_at = excluded.current_period_ends_at,
       entitlements = excluded.entitlements,
       revenuecat_event_type = excluded.revenuecat_event_type,
       revenuecat_product_id = excluded.revenuecat_product_id,
       revenuecat_event_id = excluded.revenuecat_event_id,
       revenuecat_event_timestamp_ms = excluded.revenuecat_event_timestamp_ms,
       updated_at = now()
     where subscriptions.revenuecat_event_timestamp_ms is null
        or excluded.revenuecat_event_timestamp_ms is null
        or excluded.revenuecat_event_timestamp_ms >= subscriptions.revenuecat_event_timestamp_ms`,
    [
      validatedFamilyId,
      payerUserId,
      normalizePlanId(event.product_id),
      normalizeSubscriptionStatus(event.type, event.period_type),
      event.store ?? 'revenuecat',
      event.expiration_at_ms ? new Date(event.expiration_at_ms) : null,
      normalizeEntitlements(event.entitlement_ids),
      event.type,
      event.product_id ?? null,
      event.id ?? null,
      event.event_timestamp_ms ?? null
    ]
  );

  return {
    received: true
  };
});

// ─── CUSTODY ARRANGEMENT ROUTES ───────────────────────────────────────────────

app.get('/families/:familyId/custody', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const coParents = await getCustodyCoParents(familyId, user.id);

  const arrResult = await pool.query<{
    id: string; arrangement_type: string; config: Record<string, unknown>;
    expense_split_pct_a: number; legal_basis: string | null; status: string;
    proposed_by_user_id: string; confirmed_by_user_id: string | null;
    proposed_at: Date; confirmed_at: Date | null;
  }>(
    `select id, arrangement_type, config, expense_split_pct_a, legal_basis, status,
            proposed_by_user_id, confirmed_by_user_id, proposed_at, confirmed_at
     from custody_arrangements
     where family_id = $1 and status in ('active','pending')
     order by proposed_at desc limit 1`,
    [familyId]
  );
  const arr = arrResult.rows[0] ?? null;

  let todayTurno: { parent_user_id: string; display_name: string } | null = null;
  if (arr && arr.status === 'active') {
    // La app solo guarda parent_a_user_id: el progenitor B es el otro miembro.
    const cfgA = arr.config.parent_a_user_id as string | undefined;
    const parentB = [coParents.self.userId, coParents.other.userId].find((id) => id && id !== cfgA);
    const turno = calcTurno(arr.arrangement_type, { parent_b_user_id: parentB, ...arr.config }, new Date());
    if (turno) {
      const nameResult = await pool.query<{ display_name: string }>(
        `select display_name from users where id = $1`,
        [turno.parentUserId]
      );
      todayTurno = {
        parent_user_id: turno.parentUserId,
        display_name: nameResult.rows[0]?.display_name ?? 'Progenitor'
      };
    }
  }

  let pendingCR: Record<string, unknown> | null = null;
  if (arr) {
    const crResult = await pool.query<{ id: string; requested_by_user_id: string; new_arrangement_type: string; new_config: Record<string, unknown>; new_expense_split_pct_a: number | null; created_at: Date }>(
      `select id, requested_by_user_id, new_arrangement_type, new_config, new_expense_split_pct_a, created_at
       from custody_change_requests
       where family_id = $1 and status = 'pending'
       order by created_at desc limit 1`,
      [familyId]
    );
    if (crResult.rows[0]) {
      pendingCR = { ...crResult.rows[0] };
    }
  }

  return reply.send({
    arrangement: arr ? { ...arr, today_turno: todayTurno } : null,
    pending_change_request: pendingCR
  });
});

// --- Broadcast ---

const broadcastSchema = z.object({
  title: z.string().min(1).max(100),
  body: z.string().min(1).max(500),
});

app.post('/families/:familyId/broadcast', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const { title, body } = broadcastSchema.parse(request.body);

  await requireManager(familyId, user.id);

  // Fire-and-forget — topic send must not fail the request
  sendFcmTopicNotification(familyId, { title, body }).catch((err) => {
    console.error('[broadcast] FCM topic error:', err);
  });

  return reply.status(200).send({ sent: true });
});

// --- Custody ---

app.post('/families/:familyId/custody', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const coParents = await getCustodyCoParents(familyId, user.id);
  const body = proposeCustodySchema.parse(request.body);

  const existing = await pool.query(
    `select id from custody_arrangements where family_id = $1 and status in ('active','pending') limit 1`,
    [familyId]
  );
  if (existing.rows.length > 0) {
    throw app.httpErrors.conflict('arrangement_already_exists');
  }

  const result = await pool.query<{ id: string }>(
    `insert into custody_arrangements
       (family_id, arrangement_type, config, expense_split_pct_a, legal_basis, proposed_by_user_id)
     values ($1,$2,$3,$4,$5,$6)
     returning id`,
    [familyId, body.arrangement_type, body.config, body.expense_split_pct_a ?? 50, body.legal_basis ?? null, user.id]
  );
  const id = result.rows[0].id;

  await writeAudit(pool, familyId, user.id, 'custody_proposed', 'custody_arrangement', id);

  sendFcmNotification(coParents.other.fcmToken, {
    title: 'Nuevo acuerdo de custodia',
    body: `${coParents.self.displayName} propuso un régimen de custodia. Revísalo.`
  }).catch(() => {});

  return reply.code(201).send({ id, status: 'pending' });
});

app.post('/families/:familyId/custody/confirm', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  await getCustodyCoParents(familyId, user.id);

  const arrResult = await pool.query<{ id: string; proposed_by_user_id: string }>(
    `select id, proposed_by_user_id from custody_arrangements
     where family_id = $1 and status = 'pending' limit 1`,
    [familyId]
  );
  const arr = arrResult.rows[0];
  if (!arr) throw app.httpErrors.notFound('no_pending_arrangement');
  if (arr.proposed_by_user_id === user.id) throw app.httpErrors.forbidden('cannot_self_confirm');

  await pool.query(
    `update custody_arrangements
     set status='active', confirmed_by_user_id=$1, confirmed_at=now()
     where id=$2`,
    [user.id, arr.id]
  );
  await writeAudit(pool, familyId, user.id, 'custody_confirmed', 'custody_arrangement', arr.id);

  return reply.send({ id: arr.id, status: 'active' });
});

app.post('/families/:familyId/custody/cancel', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  await getCustodyCoParents(familyId, user.id);

  const arrResult = await pool.query<{ id: string; proposed_by_user_id: string }>(
    `select id, proposed_by_user_id from custody_arrangements
     where family_id = $1 and status = 'pending' limit 1`,
    [familyId]
  );
  const arr = arrResult.rows[0];
  if (!arr) throw app.httpErrors.notFound('no_pending_arrangement');
  if (arr.proposed_by_user_id !== user.id) throw app.httpErrors.forbidden('only_proposer_can_cancel');

  await pool.query(
    `update custody_arrangements set status='archived', archived_at=now() where id=$1`,
    [arr.id]
  );
  await writeAudit(pool, familyId, user.id, 'custody_cancelled', 'custody_arrangement', arr.id);

  return reply.send({ cancelled: true });
});

app.post('/families/:familyId/custody/change-request', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const coParents = await getCustodyCoParents(familyId, user.id);
  const body = changeRequestSchema.parse(request.body);

  const activeArr = await pool.query<{ id: string }>(
    `select id from custody_arrangements where family_id=$1 and status='active' limit 1`,
    [familyId]
  );
  if (!activeArr.rows[0]) throw app.httpErrors.notFound('no_active_arrangement');

  const crId = await withTransaction(async (client) => {
    await client.query(
      `update custody_change_requests set status='cancelled' where family_id=$1 and status='pending'`,
      [familyId]
    );
    const ins = await client.query<{ id: string }>(
      `insert into custody_change_requests
         (family_id, requested_by_user_id, new_arrangement_type, new_config, new_expense_split_pct_a, new_legal_basis)
       values ($1,$2,$3,$4,$5,$6)
       returning id`,
      [familyId, user.id, body.new_arrangement_type, body.new_config, body.new_expense_split_pct_a ?? null, body.new_legal_basis ?? null]
    );
    return ins.rows[0].id;
  });

  await writeAudit(pool, familyId, user.id, 'custody_change_requested', 'custody_change_request', crId);

  sendFcmNotification(coParents.other.fcmToken, {
    title: 'Solicitud de cambio de custodia',
    body: `${coParents.self.displayName} solicita cambiar el régimen de custodia.`
  }).catch(() => {});

  return reply.code(201).send({ id: crId, status: 'pending' });
});

app.patch('/families/:familyId/custody/change-request/:requestId', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const { requestId } = changeRequestParamsSchema.parse(request.params);
  await getCustodyCoParents(familyId, user.id);
  const body = changeRequestActionSchema.parse(request.body);

  const crResult = await pool.query<{
    id: string; requested_by_user_id: string; new_arrangement_type: string;
    new_config: Record<string, unknown>; new_expense_split_pct_a: number | null; new_legal_basis: string | null;
  }>(
    `select id, requested_by_user_id, new_arrangement_type, new_config, new_expense_split_pct_a, new_legal_basis
     from custody_change_requests where id=$1 and family_id=$2 and status='pending'`,
    [requestId, familyId]
  );
  const cr = crResult.rows[0];
  if (!cr) throw app.httpErrors.notFound('change_request_not_found');
  if (cr.requested_by_user_id === user.id) throw app.httpErrors.forbidden('cannot_self_respond');

  if (body.action === 'reject') {
    await pool.query(
      `update custody_change_requests set status='rejected', responded_by_user_id=$1, responded_at=now() where id=$2`,
      [user.id, cr.id]
    );
    await writeAudit(pool, familyId, user.id, 'custody_change_rejected', 'custody_change_request', cr.id);
    return reply.send({ request_id: cr.id, status: 'rejected' });
  }

  // approve: archive old arrangement, create new active one
  const newArrId = await withTransaction(async (client) => {
    const oldArr = await client.query<{ id: string; expense_split_pct_a: number; legal_basis: string | null }>(
      `select id, expense_split_pct_a, legal_basis from custody_arrangements where family_id=$1 and status='active' limit 1`,
      [familyId]
    );
    if (oldArr.rows[0]) {
      await client.query(
        `update custody_arrangements set status='archived', archived_at=now() where id=$1`,
        [oldArr.rows[0].id]
      );
    }
    const splitPct = cr.new_expense_split_pct_a ?? oldArr.rows[0]?.expense_split_pct_a ?? 50;
    const legalBasis = cr.new_legal_basis ?? oldArr.rows[0]?.legal_basis ?? null;
    const ins = await client.query<{ id: string }>(
      `insert into custody_arrangements
         (family_id, arrangement_type, config, expense_split_pct_a, legal_basis, status, proposed_by_user_id, confirmed_by_user_id, confirmed_at)
       values ($1,$2,$3,$4,$5,'active',$6,$7,now())
       returning id`,
      [familyId, cr.new_arrangement_type, cr.new_config, splitPct, legalBasis, cr.requested_by_user_id, user.id]
    );
    await client.query(
      `update custody_change_requests set status='approved', responded_by_user_id=$1, responded_at=now() where id=$2`,
      [user.id, cr.id]
    );
    return ins.rows[0].id;
  });

  await writeAudit(pool, familyId, user.id, 'custody_change_approved', 'custody_change_request', cr.id);
  return reply.send({ request_id: cr.id, status: 'approved', new_arrangement_id: newArrId });
});

// ─── CUSTODY SWAPS (INTERCAMBIO DE DÍAS) ──────────────────────────────────────

app.post('/families/:familyId/custody/swaps', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const input = custodySwapCreateSchema.parse(request.body);
  const coParents = await getCustodyCoParents(familyId, user.id);

  const expiresAt = resolveSwapExpiry(input.original_date, input.expires_at);
  if (!expiresAt) {
    return reply.code(400).send({ error: 'cannot_swap_past_date', message: 'No se puede solicitar cambio para una fecha pasada' });
  }

  const result = await pool.query<{ id: string }>(
    `insert into custody_swap_requests
       (family_id, requester_id, original_date, proposed_date, reason, status, expires_at)
     values ($1, $2, $3, $4, $5, 'pending', $6)
     returning id`,
    [familyId, user.id, input.original_date, input.proposed_date ?? null, input.reason ?? null, expiresAt]
  );

  const swapId = result.rows[0].id;
  await writeAudit(pool, familyId, user.id, 'custody_swap_requested', 'custody_swap_request', swapId);

  if (coParents.other.fcmToken) {
    sendFcmNotification(coParents.other.fcmToken, {
      title: 'Solicitud de cambio de custodia',
      body: `${coParents.self.displayName} solicitó intercambiar el día ${input.original_date}`,
      data: { type: 'custody_swap', swap_id: swapId, family_id: familyId }
    });
  }

  return reply.code(201).send({
    id: swapId,
    status: 'pending',
    original_date: input.original_date,
    proposed_date: input.proposed_date ?? null,
    expires_at: expiresAt.toISOString()
  });
});

app.get('/families/:familyId/custody/swaps', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  await getCustodyCoParents(familyId, user.id);

  await pool.query(
    `update custody_swap_requests
     set status = 'expired', updated_at = now()
     where family_id = $1 and status in ('pending', 'counter_proposed') and expires_at < now()`,
    [familyId]
  );

  const result = await pool.query(
    `select csr.id, csr.family_id, csr.requester_id, csr.original_date::text, csr.proposed_date::text,
            csr.reason, csr.status, csr.counter_date::text, csr.counter_reason,
            csr.responded_by_id, csr.responded_at, csr.expires_at, csr.agreement_hash,
            csr.created_at, csr.updated_at,
            ur.display_name as requester_name,
            ub.display_name as responded_by_name
     from custody_swap_requests csr
     left join users ur on ur.id = csr.requester_id
     left join users ub on ub.id = csr.responded_by_id
     where csr.family_id = $1
     order by csr.created_at desc
     limit 50`,
    [familyId]
  );

  return reply.send({ swaps: result.rows });
});

app.post('/families/:familyId/custody/swaps/:swapId/respond', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId, swapId } = custodySwapParamsSchema.parse(request.params);
  const input = custodySwapRespondSchema.parse(request.body);
  const coParents = await getCustodyCoParents(familyId, user.id);

  const swapResult = await pool.query<{
    id: string; family_id: string; requester_id: string; original_date: string; proposed_date: string | null; status: string; expires_at: Date;
  }>(
    `select id, family_id, requester_id, original_date::text, proposed_date::text, status, expires_at
     from custody_swap_requests
     where id = $1 and family_id = $2`,
    [swapId, familyId]
  );

  if (swapResult.rows.length === 0) {
    return reply.code(404).send({ error: 'swap_not_found', message: 'Solicitud no encontrada' });
  }

  const swap = swapResult.rows[0];

  if (swap.status !== 'pending' && swap.status !== 'counter_proposed') {
    return reply.code(409).send({ error: 'swap_already_resolved', message: `La solicitud ya está en estado ${swap.status}` });
  }

  if (new Date(swap.expires_at) < new Date()) {
    await pool.query(`update custody_swap_requests set status = 'expired', updated_at = now() where id = $1`, [swapId]);
    return reply.code(410).send({ error: 'swap_expired', message: 'La solicitud ha expirado' });
  }

  if (input.action === 'accept') {
    const agreementHash = createHash('sha256')
      .update(`${swap.id}:${swap.family_id}:${swap.requester_id}:${user.id}:${swap.original_date}:${swap.proposed_date ?? ''}:${new Date().toISOString()}`)
      .digest('hex');

    await withTransaction(async (client) => {
      await client.query(
        `update custody_swap_requests
         set status = 'accepted', responded_by_id = $1, responded_at = now(),
             agreement_hash = $2, updated_at = now()
         where id = $3`,
        [user.id, agreementHash, swapId]
      );

      await client.query(
        `insert into events
           (family_id, child_id, created_by_user_id, title, notes, event_date, event_type)
         select $1, c.id, $2, $3, $4, $5::date, 'entrega'
         from children c
         where c.family_id = $1 and c.is_active = true
         order by c.created_at asc
         limit 1`,
        [
          familyId,
          user.id,
          `Custodia intercambiada (${coParents.self.displayName} / ${coParents.other.displayName})`,
          `Acuerdo mutuo de intercambio para el día ${swap.original_date}${swap.proposed_date ? ' por el ' + swap.proposed_date : ''}. Verificado SHA-256: ${agreementHash.slice(0, 16)}...`,
          swap.original_date
        ]
      );
    });

    await writeAudit(pool, familyId, user.id, 'custody_swap_accepted', 'custody_swap_request', swapId);

    if (coParents.other.fcmToken) {
      sendFcmNotification(coParents.other.fcmToken, {
        title: 'Cambio de custodia aceptado',
        body: `${coParents.self.displayName} aceptó el cambio para el día ${swap.original_date}`,
        data: { type: 'custody_swap', swap_id: swapId, status: 'accepted' }
      });
    }

    return reply.send({ id: swapId, status: 'accepted', agreement_hash: agreementHash });
  }

  if (input.action === 'reject') {
    await pool.query(
      `update custody_swap_requests
       set status = 'rejected', responded_by_id = $1, responded_at = now(), updated_at = now()
       where id = $2`,
      [user.id, swapId]
    );

    await writeAudit(pool, familyId, user.id, 'custody_swap_rejected', 'custody_swap_request', swapId);

    if (coParents.other.fcmToken) {
      sendFcmNotification(coParents.other.fcmToken, {
        title: 'Solicitud de custodia rechazada',
        body: `${coParents.self.displayName} no pudo aceptar el cambio para el día ${swap.original_date}`,
        data: { type: 'custody_swap', swap_id: swapId, status: 'rejected' }
      });
    }

    return reply.send({ id: swapId, status: 'rejected' });
  }

  if (input.action === 'counter_propose') {
    if (!input.counter_date) {
      return reply.code(400).send({ error: 'counter_date_required', message: 'Se requiere una fecha para la contrapropuesta' });
    }

    await pool.query(
      `update custody_swap_requests
       set status = 'counter_proposed', counter_date = $1, counter_reason = $2,
           responded_by_id = $3, responded_at = now(), updated_at = now()
       where id = $4`,
      [input.counter_date, input.counter_reason ?? null, user.id, swapId]
    );

    await writeAudit(pool, familyId, user.id, 'custody_swap_counter_proposed', 'custody_swap_request', swapId);

    if (coParents.other.fcmToken) {
      sendFcmNotification(coParents.other.fcmToken, {
        title: 'Contrapropuesta de custodia recibida',
        body: `${coParents.self.displayName} propone cambiar por el día ${input.counter_date}`,
        data: { type: 'custody_swap', swap_id: swapId, status: 'counter_proposed' }
      });
    }

    return reply.send({ id: swapId, status: 'counter_proposed', counter_date: input.counter_date });
  }
});

app.post('/families/:familyId/custody/swaps/:swapId/cancel', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId, swapId } = custodySwapParamsSchema.parse(request.params);
  await requireActiveMember(familyId, user.id);

  const swap = await pool.query<{ id: string; requester_id: string; status: string }>(
    `select id, requester_id, status from custody_swap_requests where id = $1 and family_id = $2`,
    [swapId, familyId]
  );

  if (swap.rows.length === 0) {
    return reply.code(404).send({ error: 'swap_not_found', message: 'Solicitud no encontrada' });
  }

  if (swap.rows[0].requester_id !== user.id) {
    return reply.code(403).send({ error: 'only_requester_can_cancel', message: 'Solo el solicitante puede cancelar' });
  }

  if (swap.rows[0].status !== 'pending' && swap.rows[0].status !== 'counter_proposed') {
    return reply.code(409).send({ error: 'cannot_cancel_resolved', message: 'No se puede cancelar una solicitud resuelta' });
  }

  await pool.query(
    `update custody_swap_requests set status = 'cancelled', updated_at = now() where id = $1`,
    [swapId]
  );

  await writeAudit(pool, familyId, user.id, 'custody_swap_cancelled', 'custody_swap_request', swapId);
  return reply.send({ id: swapId, status: 'cancelled' });
});

// ─── CUSTODY CHECK-INS (ENTREGA Y RECEPCIÓN) ──────────────────────────────────

app.get('/families/:familyId/custody/checkin-settings', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  await getCustodyCoParents(familyId, user.id);

  const result = await pool.query<{ custody_checkin_enabled: boolean }>(
    `select custody_checkin_enabled from families where id = $1`,
    [familyId]
  );

  return reply.send({
    family_id: familyId,
    custody_checkin_enabled: result.rows[0]?.custody_checkin_enabled ?? false
  });
});

app.patch('/families/:familyId/custody/checkin-settings', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const input = custodyCheckinSettingsSchema.parse(request.body);
  await getCustodyCoParents(familyId, user.id);

  await pool.query(
    `update families set custody_checkin_enabled = $1 where id = $2`,
    [input.enabled, familyId]
  );

  await writeAudit(pool, familyId, user.id, 'custody_checkin_settings_updated', 'family', familyId);
  return reply.send({
    family_id: familyId,
    custody_checkin_enabled: input.enabled
  });
});

app.post('/families/:familyId/custody/checkins', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const input = custodyCheckinCreateSchema.parse(request.body);
  const coParents = await getCustodyCoParents(familyId, user.id);

  const result = await pool.query<{ id: string; checkin_time: Date }>(
    `insert into custody_checkins
       (family_id, user_id, checkin_type, checkin_time, note)
     values ($1, $2, $3, now(), $4)
     returning id, checkin_time`,
    [familyId, user.id, input.checkin_type, input.note ?? null]
  );

  const checkinId = result.rows[0].id;
  const checkinTime = result.rows[0].checkin_time;
  await writeAudit(pool, familyId, user.id, 'custody_checkin_registered', 'custody_checkin', checkinId);

  const timeStr = checkinTime.toLocaleTimeString('es-MX', { hour: '2-digit', minute: '2-digit', timeZone: 'America/Mexico_City' });

  if (coParents.other.fcmToken) {
    sendFcmNotification(coParents.other.fcmToken, {
      title: 'Punto de entrega alcanzado',
      body: `${coParents.self.displayName} llegó al punto de entrega (${timeStr})`,
      data: { type: 'custody_checkin', checkin_id: checkinId, family_id: familyId }
    });
  }

  return reply.code(201).send({
    id: checkinId,
    checkin_type: input.checkin_type,
    checkin_time: checkinTime.toISOString(),
    status: 'pending_confirmation'
  });
});

app.get('/families/:familyId/custody/checkins', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  await getCustodyCoParents(familyId, user.id);

  const result = await pool.query(
    `select cc.id, cc.family_id, cc.user_id, cc.checkin_type, cc.checkin_time, cc.note,
            cc.confirmed_by_id, cc.confirmed_at, cc.created_at,
            u.display_name as user_name,
            uc.display_name as confirmed_by_name
     from custody_checkins cc
     join users u on u.id = cc.user_id
     left join users uc on uc.id = cc.confirmed_by_id
     where cc.family_id = $1
     order by cc.checkin_time desc
     limit 30`,
    [familyId]
  );

  return reply.send({ checkins: result.rows });
});

app.post('/families/:familyId/custody/checkins/:checkinId/confirm', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId, checkinId } = custodyCheckinParamsSchema.parse(request.params);
  const coParents = await getCustodyCoParents(familyId, user.id);

  const checkin = await pool.query<{ id: string; user_id: string; confirmed_at: Date | null }>(
    `select id, user_id, confirmed_at from custody_checkins where id = $1 and family_id = $2`,
    [checkinId, familyId]
  );

  if (checkin.rows.length === 0) {
    return reply.code(404).send({ error: 'checkin_not_found', message: 'Check-in no encontrado' });
  }

  if (checkin.rows[0].confirmed_at) {
    return reply.code(409).send({ error: 'already_confirmed', message: 'Este check-in ya fue confirmado' });
  }

  if (checkin.rows[0].user_id === user.id) {
    return reply.code(400).send({ error: 'cannot_confirm_own_checkin', message: 'La confirmación debe hacerla el otro co-padre' });
  }

  await pool.query(
    `update custody_checkins
     set confirmed_by_id = $1, confirmed_at = now()
     where id = $2`,
    [user.id, checkinId]
  );

  await writeAudit(pool, familyId, user.id, 'custody_checkin_confirmed', 'custody_checkin', checkinId);

  if (coParents.other.fcmToken) {
    sendFcmNotification(coParents.other.fcmToken, {
      title: 'Entrega confirmada',
      body: `${coParents.self.displayName} ha confirmado la recepción exitosa`,
      data: { type: 'custody_checkin', checkin_id: checkinId, status: 'confirmed' }
    });
  }

  return reply.send({ id: checkinId, status: 'confirmed' });
});

// ─── CUSTODY HOLIDAYS & VACATIONS (PERIODOS ESPECIALES) ────────────────────────

app.get('/families/:familyId/custody/holidays', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  await getCustodyCoParents(familyId, user.id);

  const result = await pool.query(
    `select id, family_id, name,
            to_char(start_date, 'YYYY-MM-DD') as start_date,
            to_char(end_date, 'YYYY-MM-DD') as end_date,
            assigned_to, notes, created_at
     from custody_holiday_periods
     where family_id = $1
     order by start_date asc`,
    [familyId]
  );

  return reply.send({ holidays: result.rows });
});

app.post('/families/:familyId/custody/holidays', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const input = custodyHolidayCreateSchema.parse(request.body);
  const coParents = await getCustodyCoParents(familyId, user.id);

  const result = await pool.query<{ id: string }>(
    `insert into custody_holiday_periods
       (family_id, name, start_date, end_date, assigned_to, notes)
     values ($1, $2, $3, $4, $5, $6)
     returning id`,
    [familyId, input.name, input.start_date, input.end_date, input.assigned_to, input.notes ?? null]
  );

  const holidayId = result.rows[0].id;
  await writeAudit(pool, familyId, user.id, 'custody_holiday_created', 'custody_holiday_period', holidayId);

  if (coParents.other.fcmToken) {
    sendFcmNotification(coParents.other.fcmToken, {
      title: 'Período especial registrado',
      body: `${coParents.self.displayName} registró: ${input.name} (${input.start_date} al ${input.end_date})`,
      data: { type: 'custody_holiday', holiday_id: holidayId }
    });
  }

  return reply.code(201).send({
    id: holidayId,
    name: input.name,
    start_date: input.start_date,
    end_date: input.end_date,
    assigned_to: input.assigned_to,
    notes: input.notes ?? null
  });
});

app.delete('/families/:familyId/custody/holidays/:holidayId', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId, holidayId } = custodyHolidayParamsSchema.parse(request.params);
  await getCustodyCoParents(familyId, user.id);

  const del = await pool.query(
    `delete from custody_holiday_periods where id = $1 and family_id = $2 returning id`,
    [holidayId, familyId]
  );

  if (del.rows.length === 0) {
    return reply.code(404).send({ error: 'holiday_not_found', message: 'Período no encontrado' });
  }

  await writeAudit(pool, familyId, user.id, 'custody_holiday_deleted', 'custody_holiday_period', holidayId);
  return reply.send({ id: holidayId, deleted: true });
});

// ─── MÓDULO DE TAREAS COMPARTIDAS (STITCH SPEC) ───────────────────────────────

const taskCreateSchema = z.object({
  title: z.string().trim().min(1).max(180),
  description: z.string().trim().max(1000).optional(),
  childId: z.string().uuid().optional().nullable(),
  category: z.enum(['general', 'tramites', 'escuela', 'salud', 'compras']).default('general'),
  priority: z.enum(['low', 'medium', 'high']).default('medium'),
  dueDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional().nullable(),
  assignedToUserId: z.string().uuid().optional().nullable(),
  checklist: z.array(z.object({
    id: z.string().optional(),
    item: z.string().trim().min(1).max(180),
    completed: z.boolean().default(false)
  })).default([])
});

const taskUpdateSchema = z.object({
  title: z.string().trim().min(1).max(180).optional(),
  description: z.string().trim().max(1000).optional().nullable(),
  childId: z.string().uuid().optional().nullable(),
  category: z.enum(['general', 'tramites', 'escuela', 'salud', 'compras']).optional(),
  priority: z.enum(['low', 'medium', 'high']).optional(),
  status: z.enum(['pending', 'completed']).optional(),
  dueDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional().nullable(),
  assignedToUserId: z.string().uuid().optional().nullable(),
  checklist: z.array(z.object({
    id: z.string().optional(),
    item: z.string().trim().min(1).max(180),
    completed: z.boolean().default(false)
  })).optional()
});

// GET /families/:familyId/tasks
app.get('/families/:familyId/tasks', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  await requireActiveMember(familyId, user.id);

  const result = await pool.query(
    `select t.id, t.family_id, t.child_id, t.title, t.description, t.category, t.priority,
            t.status, to_char(t.due_date, 'YYYY-MM-DD') as due_date,
            t.assigned_to_user_id, t.created_by_user_id, t.completed_by_user_id,
            t.completed_at, t.checklist, t.created_at, t.updated_at,
            c.display_name as child_name,
            u_assigned.display_name as assigned_to_name,
            u_created.display_name as created_by_name
     from family_tasks t
     left join children c on c.id = t.child_id
     left join users u_assigned on u_assigned.id = t.assigned_to_user_id
     left join users u_created on u_created.id = t.created_by_user_id
     where t.family_id = $1
     order by case when t.status = 'pending' then 0 else 1 end,
              t.due_date asc nulls last,
              t.created_at desc`,
    [familyId]
  );

  return reply.send({ tasks: result.rows });
});

// POST /families/:familyId/tasks
app.post('/families/:familyId/tasks', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const input = taskCreateSchema.parse(request.body);
  await requireManager(familyId, user.id);

  if (input.childId) {
    await requireActiveChild(familyId, input.childId);
  }
  if (input.assignedToUserId) {
    await requireActiveMember(familyId, input.assignedToUserId);
  }

  const result = await pool.query<{ id: string }>(
    `insert into family_tasks
       (family_id, child_id, title, description, category, priority, due_date, assigned_to_user_id, created_by_user_id, checklist)
     values ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
     returning id`,
    [
      familyId,
      input.childId ?? null,
      input.title,
      input.description ?? null,
      input.category,
      input.priority,
      input.dueDate ?? null,
      input.assignedToUserId ?? null,
      user.id,
      JSON.stringify(input.checklist)
    ]
  );

  const taskId = result.rows[0].id;
  await writeAudit(pool, familyId, user.id, 'task.created', 'family_tasks', taskId, {
    title: input.title,
    category: input.category
  });

  return reply.code(201).send({ taskId, id: taskId });
});

// PATCH /families/:familyId/tasks/:taskId
app.patch('/families/:familyId/tasks/:taskId', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const { taskId } = z.object({ taskId: uuidSchema }).parse(request.params);
  const input = taskUpdateSchema.parse(request.body);
  await requireManager(familyId, user.id);

  const current = await pool.query(
    `select id, status from family_tasks where id = $1 and family_id = $2`,
    [taskId, familyId]
  );
  if (current.rows.length === 0) {
    return reply.code(404).send({ error: 'task_not_found', message: 'Tarea no encontrada' });
  }
  if (input.assignedToUserId) {
    await requireActiveMember(familyId, input.assignedToUserId);
  }

  const updates: string[] = [];
  const values: any[] = [];
  let idx = 1;

  if (input.title !== undefined) {
    updates.push(`title = $${idx++}`);
    values.push(input.title);
  }
  if (input.description !== undefined) {
    updates.push(`description = $${idx++}`);
    values.push(input.description);
  }
  if (input.childId !== undefined) {
    updates.push(`child_id = $${idx++}`);
    values.push(input.childId);
  }
  if (input.category !== undefined) {
    updates.push(`category = $${idx++}`);
    values.push(input.category);
  }
  if (input.priority !== undefined) {
    updates.push(`priority = $${idx++}`);
    values.push(input.priority);
  }
  if (input.dueDate !== undefined) {
    updates.push(`due_date = $${idx++}`);
    values.push(input.dueDate);
  }
  if (input.assignedToUserId !== undefined) {
    updates.push(`assigned_to_user_id = $${idx++}`);
    values.push(input.assignedToUserId);
  }
  if (input.checklist !== undefined) {
    updates.push(`checklist = $${idx++}`);
    values.push(JSON.stringify(input.checklist));
  }
  if (input.status !== undefined) {
    updates.push(`status = $${idx++}`);
    values.push(input.status);
    if (input.status === 'completed') {
      updates.push(`completed_by_user_id = $${idx++}`);
      values.push(user.id);
      updates.push(`completed_at = now()`);
    } else {
      updates.push(`completed_by_user_id = null`);
      updates.push(`completed_at = null`);
    }
  }

  updates.push(`updated_at = now()`);
  values.push(taskId, familyId);

  await pool.query(
    `update family_tasks set ${updates.join(', ')} where id = $${idx++} and family_id = $${idx++}`,
    values
  );

  await writeAudit(pool, familyId, user.id, 'task.updated', 'family_tasks', taskId, {
    status: input.status
  });

  return reply.send({ success: true, taskId });
});

// DELETE /families/:familyId/tasks/:taskId
app.delete('/families/:familyId/tasks/:taskId', { preHandler: requireAuth }, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const { taskId } = z.object({ taskId: uuidSchema }).parse(request.params);
  await requireManager(familyId, user.id);

  const del = await pool.query(
    `delete from family_tasks where id = $1 and family_id = $2 returning id`,
    [taskId, familyId]
  );
  if (del.rows.length === 0) {
    return reply.code(404).send({ error: 'task_not_found', message: 'Tarea no encontrada' });
  }

  await writeAudit(pool, familyId, user.id, 'task.deleted', 'family_tasks', taskId);
  return reply.send({ id: taskId, deleted: true });
});

// ─── AI BIFF MEDIATOR FOR CUSTODY SWAPS ────────────────────────────────────────

app.post('/families/:familyId/ai/biff-swap', {
  config: { rateLimit: { max: 15, timeWindow: '1 minute' } },
  preHandler: requireAuth
}, async (request, reply) => {
  const user = request.user!;
  const { familyId } = familyParamsSchema.parse(request.params);
  const input = biffSwapSchema.parse(request.body);
  await getCustodyCoParents(familyId, user.id);

  // Fallback rápido si no hay llaves de IA configuradas
  const child = input.child_name ? ` para la convivencia con ${input.child_name}` : '';
  const altText = input.proposed_date ? ` y ofrezco a cambio el ${input.proposed_date}` : '';
  const fallbackMessage = input.original_date
    ? `Hola. Por motivos de ${input.message.trim()}, solicito amablemente intercambiar el turno del ${input.original_date}${altText}${child}. Quedo atento(a) a tu respuesta para coordinarnos.`
    : `Hola. Debido a ${input.message.trim()}, propongo coordinar un ajuste en el turno de custodia${child}. Quedo atento(a) a tus comentarios.`;

  if (!env.GROQ_API_KEY && !env.GEMINI_API_KEY) {
    return reply.send({
      refined_message: fallbackMessage,
      tone: 'constructive',
      tips: ['Mensaje conciso y sin juicios de valor', 'Fechas y motivos claros']
    });
  }

  const biffSystemPrompt = [
    'Eres un mediador familiar experto en el método BIFF (Breve, Informativo, Firme y Amigable).',
    'Tu misión es transformar el motivo o borrador del usuario para un intercambio de turno de custodia en un mensaje cordial, constructivo, neutral y libre de reproches o confrontación.',
    'Responde ÚNICAMENTE en JSON válido con el siguiente formato exacto, sin markdown ni backticks:',
    '{"refined_message": "texto de la propuesta redactada en primera persona, formal y amable", "tone": "constructive", "tips": ["consejo 1 breve", "consejo 2 breve"]}'
  ].join('\n');

  const userPrompt = [
    `Borrador del motivo: "${input.message}"`,
    input.original_date ? `Día a cambiar: ${input.original_date}` : null,
    input.proposed_date ? `Día ofrecido a cambio: ${input.proposed_date}` : 'Sin fecha fija a cambio',
    input.child_name ? `Hijo/a: ${input.child_name}` : null
  ].filter(Boolean).join('\n');

  const aiMessages = [
    { role: 'system' as const, content: biffSystemPrompt },
    { role: 'user' as const, content: userPrompt }
  ];

  try {
    const aiResult = await executeAiChatWithFallback({
      endpoint: 'ai.biff-swap',
      messages: aiMessages,
      temperature: 0.2,
      maxTokens: 300,
      geminiStructuredOutput: {
        responseFormat: biffSwapResponseFormat,
        schema: biffSwapGeminiResponseSchema,
        correctionPrompt:
          'Tu respuesta anterior no cumplió el esquema JSON requerido. Responde ÚNICAMENTE con un objeto JSON válido: {"refined_message": string, "tone": string, "tips": string[]}, sin texto adicional ni markdown.'
      },
      config: getAiProviderConfig(),
      logger: request.log
    });

    if (aiResult.provider === 'gemini' && aiResult.parsed) {
      return reply.send({
        refined_message: aiResult.parsed.refined_message,
        tone: aiResult.parsed.tone || 'constructive',
        tips:
          aiResult.parsed.tips.length > 0
            ? aiResult.parsed.tips
            : ['Redacción neutral y sin reproches']
      });
    }

    const cleaned = stripMarkdownJsonFences(aiResult.content);
    const parsed = JSON.parse(cleaned);
    if (parsed.refined_message) {
      return reply.send({
        refined_message: parsed.refined_message,
        tone: parsed.tone ?? 'constructive',
        tips: Array.isArray(parsed.tips) ? parsed.tips : ['Redacción neutral y sin reproches']
      });
    }
  } catch (err) {
    if (err instanceof AiProviderError) {
      request.log.warn(
        {
          endpoint: 'ai.biff-swap',
          provider: err.provider,
          reason: err.reason,
          statusCode: err.statusCode,
          attempts: err.attempts,
          groqFailureReason: err.groqFailureReason
        },
        'Error controlado en AI BIFF mediator, devolviendo fallback estructurado'
      );
    } else {
      request.log.warn(
        { endpoint: 'ai.biff-swap', errorName: err instanceof Error ? err.name : 'UnknownError' },
        'Error al parsear respuesta en AI BIFF mediator, devolviendo fallback estructurado'
      );
    }
  }

  return reply.send({
    refined_message: fallbackMessage,
    tone: 'constructive',
    tips: ['Mensaje conciso y sin juicios de valor', 'Fechas y motivos claros']
  });
});

// ──────────────────────────────────────────────────────────────────────────────

app.setErrorHandler((error, request, reply) => {
  if (error instanceof z.ZodError) {
    return reply.code(400).send({
      error: 'invalid_request',
      issues: error.issues.map((issue) => ({
        path: issue.path.join('.'),
        message: issue.message
      }))
    });
  }

  request.log.error(error);
  const statusCode = isHttpError(error) ? error.statusCode : 500;

  return reply.code(statusCode).send({
    error: statusCode >= 500 ? 'internal_error' : error instanceof Error ? error.message : 'request_failed'
  });
});

if (env.NODE_ENV !== 'test') {
  await app.listen({
    host: env.HOST,
    port: env.PORT
  });

  // Aviso de cambio de turno (ajuste 1): revisa cada 30 min, una vez por familia y dia.
  const shiftTick = () => runAsSystem(() => runShiftNotices(pool, sendFcmNotification)).catch((err) => console.error('[shift-notice]', err));
  setTimeout(shiftTick, 60_000);
  setInterval(shiftTick, 30 * 60_000);
}

export { app };

async function systemContext() {
  enterSystemContext();
}

function signToken(user: AuthUser, authVersion = 0) {
  return jwt.sign({ ...user, av: authVersion }, env.JWT_SECRET, {
    algorithm: 'HS256',
    audience: 'coparentingmx-mobile',
    expiresIn: '30d',
    issuer: 'coparentingmx-api',
    subject: user.id
  });
}

async function requireAuth(request: FastifyRequest) {
  const header = request.headers.authorization;
  let token = header?.startsWith('Bearer ') ? header.slice('Bearer '.length) : null;

  if (!token && request.query && typeof request.query === 'object' && 'token' in request.query) {
    // Permitir token por query param exclusivamente para descarga de archivos autenticados
    if (request.url.includes('/files/') && request.url.includes('/download')) {
      token = (request.query as any).token as string;
    }
  }

  if (!token) {
    throw app.httpErrors.unauthorized('auth_required');
  }

  try {
    const payload = jwt.verify(token, env.JWT_SECRET, {
      audience: 'coparentingmx-mobile',
      issuer: 'coparentingmx-api',
      algorithms: ['HS256']
    }) as AuthUser & { av?: number };
    setDbUserContext(payload.id);
    const versionResult = await pool.query<{ auth_version: number }>(
      'select auth_version from users where id = $1',
      [payload.id]
    );
    const currentVersion = versionResult.rows[0]?.auth_version;
    if (currentVersion === undefined || (payload.av ?? 0) !== currentVersion) {
      throw app.httpErrors.unauthorized('invalid_token');
    }
    request.user = {
      displayName: payload.displayName,
      email: payload.email,
      id: payload.id
    };
  } catch {
    throw app.httpErrors.unauthorized('invalid_token');
  }
}

// Un gasto privado ajeno no existe para el otro padre/madre.
function isForeignPrivate(row: { is_private?: boolean; paid_by_user_id?: string }, userId: string) {
  return row.is_private === true && row.paid_by_user_id !== userId;
}

// Condicion SQL: el archivo no es el comprobante de un gasto privado ajeno.
function notForeignPrivateReceipt(fileColumn: string, userParam: string) {
  return `not exists (select 1 from expenses x where x.evidence_file_id = ${fileColumn} and x.is_private and x.paid_by_user_id <> ${userParam})`;
}

async function requireActiveMember(familyId: string, userId: string): Promise<FamilyRole> {
  const result = await pool.query<{ role: FamilyRole }>(
    `select role from family_members
     where family_id = $1 and user_id = $2 and is_active = true`,
    [familyId, userId]
  );
  const role = result.rows[0]?.role;

  if (!role) {
    throw app.httpErrors.forbidden('family_access_required');
  }

  return role;
}

async function requireManager(familyId: string, userId: string) {
  const role = await requireActiveMember(familyId, userId);

  if (!managerRoles.includes(role)) {
    throw app.httpErrors.forbidden('manager_role_required');
  }

  return role;
}

async function requirePayer(familyId: string, userId: string) {
  const role = await requireActiveMember(familyId, userId);

  if (role !== 'payer') {
    throw app.httpErrors.forbidden('payer_role_required');
  }
}

async function requireUsableEssentialAccess(familyId: string, userId: string) {
  const role = await requireManager(familyId, userId);
  const subscription = await pool.query(
    `select status, entitlements, current_period_ends_at
     from subscriptions where family_id = $1`,
    [familyId]
  );
  const row = subscription.rows[0];
  const entitlements = Array.isArray(row?.entitlements) ? row.entitlements : [];
  const hasAccess = entitlements.includes('essential_access');
  const periodValid = (row?.current_period_ends_at?.getTime?.() ?? 0) > Date.now();
  const active =
    row?.status === 'active' ||
    (row?.status === 'trialing' && periodValid) ||
    (row?.status === 'canceled' && periodValid);

  if (!hasAccess || !active) {
    throw app.httpErrors.paymentRequired('essential_access_required');
  }

  return role;
}

// Cuenta los gastos que la familia registró en el mes calendario actual (hora de Ciudad de México).
async function countFamilyExpensesThisMonth(familyId: string) {
  const result = await pool.query<{ total: string }>(
    `select count(*)::text as total
     from expenses
     where family_id = $1
       and created_at >= (date_trunc('month', now() at time zone 'America/Mexico_City') at time zone 'America/Mexico_City')`,
    [familyId]
  );

  return Number(result.rows[0]?.total ?? 0);
}

// Registrar gastos: Esencial y Plus sin límite; Gratis hasta FREE_MONTHLY_EXPENSES al mes.
async function requireExpenseCreationAccess(familyId: string, userId: string) {
  try {
    return await requireUsableEssentialAccess(familyId, userId);
  } catch (error) {
    const statusCode = (error as { statusCode?: number }).statusCode;
    if (statusCode !== 402) {
      throw error;
    }
  }

  const role = await requireManager(familyId, userId);
  const used = await countFamilyExpensesThisMonth(familyId);

  if (used >= env.FREE_MONTHLY_EXPENSES) {
    throw app.httpErrors.paymentRequired('free_expense_limit_reached');
  }

  return role;
}

// Funciones exclusivas de Plus (por ejemplo el expediente): requiere acceso vigente con ai_access.
async function requireUsablePlusAccess(familyId: string, userId: string) {
  const role = await requireActiveMember(familyId, userId);
  const subscription = await pool.query(
    `select status, entitlements, current_period_ends_at
     from subscriptions where family_id = $1`,
    [familyId]
  );
  const row = subscription.rows[0];
  const entitlements = Array.isArray(row?.entitlements) ? row.entitlements : [];
  const periodValid = (row?.current_period_ends_at?.getTime?.() ?? 0) > Date.now();
  const active =
    row?.status === 'active' ||
    (row?.status === 'trialing' && periodValid) ||
    (row?.status === 'canceled' && periodValid);

  if (!active || !entitlements.includes('essential_access') || !entitlements.includes('ai_access')) {
    throw app.httpErrors.paymentRequired('plus_access_required');
  }

  return role;
}


async function requireUsableAiAccess(familyId: string, userId: string): Promise<{
  role: string;
  isUnlimited: boolean;
  remainingCalls: number;
  maxCalls: number;
  plan: 'essential' | 'plus';
  isTrial: boolean;
  usageType: 'trial' | 'monthly';
}> {
  const role = await requireManager(familyId, userId);
  const subscription = await pool.query<{
    status: string;
    entitlements: string[];
    current_period_ends_at: Date | null;
    ai_trial_usage: number | null;
    ai_monthly_usage: number | null;
    ai_usage_period_start: Date | null;
  }>(
    `select status, entitlements, current_period_ends_at, ai_trial_usage, ai_monthly_usage, ai_usage_period_start
     from subscriptions where family_id = $1`,
    [familyId]
  );
  const row = subscription.rows[0];
  const entitlements = Array.isArray(row?.entitlements) ? row.entitlements : [];
  const hasValidPeriod = row?.status === 'active' ||
    ((row?.status === 'trialing' || row?.status === 'canceled') &&
      (row.current_period_ends_at?.getTime?.() ?? 0) > Date.now());
  const hasEssential = hasValidPeriod && entitlements.includes('essential_access');
  const hasPlus = hasEssential && entitlements.includes('ai_access');
  const isTrial = row?.status === 'trialing' && hasPlus;

  if (!hasEssential) {
    throw app.httpErrors.paymentRequired('ai_subscription_required');
  }
  const plan = hasPlus ? 'plus' : 'essential';
  const maxCalls = isTrial ? MAX_PLUS_TRIAL_CALLS : hasPlus ? MAX_PLUS_MONTHLY_CALLS : MAX_ESSENTIAL_MONTHLY_CALLS;
  const usageType = isTrial ? 'trial' : 'monthly';
  const monthStart = new Date();
  monthStart.setUTCDate(1);
  monthStart.setUTCHours(0, 0, 0, 0);
  const monthlyPeriodIsCurrent = row?.ai_usage_period_start != null &&
    new Date(row.ai_usage_period_start).getTime() >= monthStart.getTime();
  const used = isTrial
    ? Number(row?.ai_trial_usage ?? 0)
    : monthlyPeriodIsCurrent ? Number(row?.ai_monthly_usage ?? 0) : 0;

  if (used >= maxCalls) {
    throw app.httpErrors.paymentRequired(isTrial ? 'ai_trial_limit_reached' : 'ai_monthly_limit_reached');
  }

  return { role, isUnlimited: false, remainingCalls: maxCalls - used, maxCalls, plan, isTrial, usageType };
}

async function reserveAiCall(
  familyId: string,
  access: { usageType: 'trial' | 'monthly'; maxCalls: number }
): Promise<{ usageType: 'trial' | 'monthly'; monthStart?: string }> {
  if (access.usageType === 'trial') {
    const result = await pool.query(
      `update subscriptions set ai_trial_usage = coalesce(ai_trial_usage, 0) + 1
       where family_id = $1 and coalesce(ai_trial_usage, 0) < $2 returning ai_trial_usage`,
      [familyId, access.maxCalls]
    );
    if (result.rowCount === 0) throw app.httpErrors.paymentRequired('ai_trial_limit_reached');
    return { usageType: 'trial' };
  }

  const result = await pool.query(
    `update subscriptions
     set ai_monthly_usage = case
           when ai_usage_period_start is null or ai_usage_period_start < date_trunc('month', now())::date then 1
           else coalesce(ai_monthly_usage, 0) + 1
         end,
         ai_usage_period_start = date_trunc('month', now())::date
     where family_id = $1
       and (ai_usage_period_start is null
         or ai_usage_period_start < date_trunc('month', now())::date
         or coalesce(ai_monthly_usage, 0) < $2)
     returning ai_monthly_usage, ai_usage_period_start`,
    [familyId, access.maxCalls]
  );
  if (result.rowCount === 0) throw app.httpErrors.paymentRequired('ai_monthly_limit_reached');
  const monthStart = String(result.rows[0].ai_usage_period_start).slice(0, 10);
  return { usageType: 'monthly', monthStart };
}

async function releaseAiCall(
  familyId: string,
  reservation: { usageType: 'trial' | 'monthly'; monthStart?: string }
) {
  if (reservation.usageType === 'trial') {
    await pool.query(
      'update subscriptions set ai_trial_usage = greatest(0, coalesce(ai_trial_usage, 0) - 1) where family_id = $1',
      [familyId]
    );
    return;
  }
  await pool.query(
    `update subscriptions set ai_monthly_usage = greatest(0, coalesce(ai_monthly_usage, 0) - 1)
     where family_id = $1 and ai_usage_period_start = $2`,
    [familyId, reservation.monthStart]
  );
}

async function requireActiveChild(familyId: string, childId: string) {
  const result = await pool.query(
    'select id from children where id = $1 and family_id = $2 and is_active = true',
    [childId, familyId]
  );

  if (!result.rows[0]) {
    throw app.httpErrors.badRequest('child_not_found');
  }
}

async function writeAudit(
  client: Pick<typeof pool, 'query'>,
  familyId: string,
  actorUserId: string,
  action: string,
  resourceType: string,
  resourceId: string,
  metadata: Record<string, unknown> = {}
) {
  await client.query(
    `insert into audit_entries (family_id, actor_user_id, action, resource_type, resource_id, metadata)
     values ($1, $2, $3, $4, $5, $6)`,
    [familyId, actorUserId, action, resourceType, resourceId, JSON.stringify(metadata)]
  );
}

async function createUniqueInviteCode() {
  for (let attempt = 0; attempt < 5; attempt += 1) {
    const code = randomBytes(4).toString('hex').toUpperCase();
    const result = await pool.query('select code from family_invites where code = $1', [code]);

    if (!result.rows[0]) {
      return code;
    }
  }

  throw app.httpErrors.internalServerError('invite_code_generation_failed');
}

async function createPrivacyRequest(
  request: FastifyRequest,
  type: 'account_deletion' | 'data_export'
) {
  const user = request.user!;
  const input = z.object({ activeFamilyId: uuidSchema.nullable().optional() }).parse(request.body ?? {});

  if (input.activeFamilyId) {
    await requireActiveMember(input.activeFamilyId, user.id);
  }

  const requestId = `${createHash('sha256').update(user.id).digest('hex').slice(0, 32)}_${type}`;

  await pool.query(
    `insert into privacy_requests (id, user_id, active_family_id, email, type, status)
     values ($1, $2, $3, $4, $5, 'pending')
     on conflict (id) do update set
       active_family_id = excluded.active_family_id,
       email = excluded.email,
       status = 'pending',
       updated_at = now()`,
    [requestId, user.id, input.activeFamilyId ?? null, user.email, type]
  );

  if (input.activeFamilyId) {
    await writeAudit(pool, input.activeFamilyId, user.id, `privacy.${type}.requested`, 'privacy_requests', requestId);
  }

  return {
    requestId,
    status: 'pending',
    type
  };
}

function safeIsoString(value: unknown): string | null {
  if (value instanceof Date) {
    return value.toISOString();
  }
  if (typeof value === 'string' && value.trim()) {
    const trimmed = value.trim();
    const parsed = new Date(trimmed);
    if (!isNaN(parsed.getTime())) {
      return parsed.toISOString();
    }
    return trimmed;
  }
  return null;
}

function safeDateString(value: unknown): string | null {
  if (value instanceof Date) {
    return value.toISOString().slice(0, 10);
  }
  if (typeof value === 'string' && value.trim()) {
    return value.trim().slice(0, 10);
  }
  return null;
}

function mapUser(row: {
  id: string;
  email: string;
  display_name: string;
  photo_url?: string | null;
  avatar_id?: string | null;
}): AuthUser {
  return {
    avatarId: row.avatar_id ?? null,
    displayName: row.display_name,
    email: row.email,
    id: row.id,
    photoUrl: row.photo_url ?? null
  };
}

function mapChild(row: Record<string, unknown>) {
  const displayName = String(row.display_name ?? 'Perfil sin nombre');

  return {
    avatarLabel: String(row.avatar_label ?? displayName.slice(0, 1).toUpperCase()),
    birthDate: safeDateString(row.birth_date),
    displayName,
    id: String(row.id),
    isActive: row.is_active === true
  };
}

function mapMember(row: Record<string, unknown>) {
  return {
    avatarId: row.avatar_id ? String(row.avatar_id) : null,
    displayName: String(row.display_name ?? 'Adulto autorizado'),
    id: String(row.user_id),
    invitedByUserId: row.invited_by_user_id ? String(row.invited_by_user_id) : null,
    isActive: row.is_active === true,
    joinedAt: safeIsoString(row.joined_at),
    photoUrl: row.photo_url ? String(row.photo_url) : null,
    role: row.role,
    userId: String(row.user_id)
  };
}

function mapSubscription(familyId: string, row: Record<string, unknown> | undefined) {
  if (!row) {
    return {
      currentPeriodEndsAt: null,
      entitlements: [] as string[],
      familyId,
      payerUserId: null,
      planId: null,
      status: 'none',
      store: null
    };
  }

  let entitlements: string[] = [];
  if (Array.isArray(row.entitlements)) {
    entitlements = row.entitlements.map(String);
  } else if (typeof row.entitlements === 'string') {
    entitlements = row.entitlements.replace(/^\{|\}$/g, '').split(',').map((s) => s.trim()).filter(Boolean);
  }

  return {
    currentPeriodEndsAt: safeIsoString(row.current_period_ends_at),
    entitlements,
    familyId,
    payerUserId: row.payer_user_id ? String(row.payer_user_id) : null,
    planId: row.plan_id ? String(row.plan_id) : null,
    status: row.status ? String(row.status) : 'none',
    store: row.store ? String(row.store) : null
  };
}

function mapCoreRow(collection: 'events' | 'expenses' | 'agreement_requests', row: Record<string, unknown>) {
  if (collection === 'events') {
    return {
      childId: row.child_id,
      createdByUserId: row.created_by_user_id,
      date: safeDateString(row.event_date) ?? '',
      id: row.id,
      location: row.location ?? null,
      notes: row.notes ?? null,
      recurrence: row.recurrence ?? null,
      recurrenceExceptions: Array.isArray(row.recurrence_exceptions) ? row.recurrence_exceptions.map(String) : [],
      cancelReason: row.cancel_reason ?? null,
      status: row.status,
      time: row.event_time ?? null,
      title: row.title,
      type: row.event_type ?? null
    };
  }

  if (collection === 'expenses') {
    return {
      amountMXN: Number(row.amount_mxn ?? 0),
      childId: row.child_id,
      description: row.description,
      id: row.id,
      paidByUserId: row.paid_by_user_id,
      evidenceFileId: row.evidence_file_id ?? null,
      category: row.category ? String(row.category) : 'otros',
      dueDate: safeDateString(row.due_date),
      createdAt: safeIsoString(row.created_at),
      splitPctA: Number(row.split_pct_a ?? 50),
      status: row.status,
      settledByUserId: row.settled_by_user_id ?? null,
      settledAt: safeIsoString(row.settled_at),
      settlementEvidenceFileId: row.settlement_evidence_file_id ?? null,
      settlementNotes: row.settlement_notes ?? null,
      purchaseDate: safeDateString(row.purchase_date),
      notes: row.notes ?? null,
      isPrivate: row.is_private === true,
      approvalStatus: row.approval_status ? String(row.approval_status) : 'open',
      reviewedByUserId: row.reviewed_by_user_id ?? null,
      rejectReason: row.reject_reason ?? null,
      receiptRequestedAt: safeIsoString(row.receipt_requested_at),
      reviewedAt: safeIsoString(row.reviewed_at)
    };
  }

  return {
    assignedToUserId: row.assigned_to_user_id,
    childId: row.child_id,
    createdByUserId: row.created_by_user_id,
    description: row.description,
    id: row.id,
    status: row.status,
    title: row.title,
    type: row.type
  };
}

function mapFamilyFile(row: Record<string, unknown>) {
  return {
    contentType: String(row.content_type),
    createdAt: safeIsoString(row.created_at),
    createdByUserId: String(row.created_by_user_id),
    displayName: String(row.display_name),
    familyId: String(row.family_id),
    folder: row.folder,
    id: String(row.id),
    size: Number(row.size_bytes ?? 0),
    storagePath: String(row.storage_path)
  };
}

function tableForCoreCollection(collection: 'events' | 'expenses' | 'agreement_requests') {
  return collection;
}

function isAllowedContentType(contentType: string) {
  return (
    contentType.startsWith('image/') ||
    contentType.startsWith('video/') ||
    contentType === 'application/pdf'
  );
}

function sanitizeDisplayName(value: string) {
  return value.trim() || 'archivo-familiar';
}

function sanitizePathSegment(value: string) {
  return sanitizeDisplayName(value)
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/[^a-zA-Z0-9._-]+/g, '-')
    .replace(/^-+|-+$/g, '')
    .slice(0, 80) || 'archivo';
}

function buildStoragePath(familyId: string, folder: string, fileId: string, displayName: string) {
  return `families/${familyId}/${folder}/${fileId}-${sanitizePathSegment(displayName)}`;
}

function safeUploadPath(storagePath: string) {
  const relative = normalize(storagePath);

  if (relative.startsWith('..') || relative.includes('..\\') || relative.includes('../')) {
    throw app.httpErrors.badRequest('invalid_storage_path');
  }

  return join(env.UPLOAD_ROOT, relative);
}

function randomUuid() {
  return randomUUID();
}

function normalizePlanId(productId: string | null | undefined) {
  if (!productId) {
    return null;
  }

  if (productId.includes('plus_ia_yearly') || productId.includes('plus_yearly') || productId.includes('plus_annual')) {
    return 'plus_ia_yearly';
  }

  if (productId.includes('plus_ia_monthly') || productId.includes('plus')) {
    return 'plus_ia_monthly';
  }

  if (productId.includes('essential_yearly') || productId.includes('essential_annual')) {
    return 'essential_yearly';
  }

  if (productId.includes('essential_monthly') || productId.includes('essential')) {
    return 'essential_monthly';
  }

  return null;
}

function normalizeSubscriptionStatus(eventType: string, periodType?: string) {
  if (['INITIAL_PURCHASE', 'RENEWAL', 'UNCANCELLATION', 'NON_RENEWING_PURCHASE', 'PRODUCT_CHANGE'].includes(eventType)) {
    // RevenueCat marca las pruebas gratis con period_type TRIAL.
    return periodType?.toUpperCase() === 'TRIAL' ? 'trialing' : 'active';
  }

  if (eventType === 'BILLING_ISSUE') {
    return 'past_due';
  }

  if (eventType === 'EXPIRATION') {
    return 'expired';
  }

  if (eventType === 'CANCELLATION') {
    return 'canceled';
  }

  return 'none';
}

function normalizeEntitlements(entitlementIds: string[] | null | undefined) {
  if (!entitlementIds) {
    return [];
  }

  return ['essential_access', 'ai_access'].filter((entitlement) =>
    entitlementIds.includes(entitlement)
  );
}

function readMultipartField(field: unknown) {
  if (!field || Array.isArray(field) || typeof field !== 'object' || !('value' in field)) {
    return undefined;
  }

  return field.value;
}

function isHttpError(error: unknown): error is Error & { statusCode: number } {
  return (
    error instanceof Error &&
    'statusCode' in error &&
    typeof (error as { statusCode?: unknown }).statusCode === 'number'
  );
}

function isValidBirthDate(value: string): boolean {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) {
    return false;
  }
  const [y, m, d] = value.split('-').map(Number);
  const parsed = new Date(Date.UTC(y, m - 1, d));
  if (
    parsed.getUTCFullYear() !== y ||
    parsed.getUTCMonth() !== m - 1 ||
    parsed.getUTCDate() !== d
  ) {
    return false;
  }
  if (y < 1990) {
    return false;
  }
  // Margen de +1 día para cubrir husos horarios adelantados respecto a UTC
  const tomorrow = Date.now() + 24 * 60 * 60 * 1000;
  return parsed.getTime() <= tomorrow;
}

function isSafeProfilePhotoUrl(value: string): boolean {
  if (/^\/avatars\/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.(jpg|jpeg|png|webp)$/i.test(value)) {
    return true;
  }
  if (!value.startsWith('https://')) {
    return false;
  }
  try {
    const parsed = new URL(value);
    return parsed.protocol === 'https:' && parsed.hostname.length > 0;
  } catch {
    return false;
  }
}

function detectImageExtension(bytes: Buffer): { ext: 'jpg' | 'png' | 'webp'; mime: string } | null {
  if (bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) {
    return { ext: 'jpg', mime: 'image/jpeg' };
  }
  if (
    bytes.length >= 8 &&
    bytes[0] === 0x89 &&
    bytes[1] === 0x50 &&
    bytes[2] === 0x4e &&
    bytes[3] === 0x47 &&
    bytes[4] === 0x0d &&
    bytes[5] === 0x0a &&
    bytes[6] === 0x1a &&
    bytes[7] === 0x0a
  ) {
    return { ext: 'png', mime: 'image/png' };
  }
  if (
    bytes.length >= 12 &&
    bytes.subarray(0, 4).toString('ascii') === 'RIFF' &&
    bytes.subarray(8, 12).toString('ascii') === 'WEBP'
  ) {
    return { ext: 'webp', mime: 'image/webp' };
  }
  return null;
}

async function cleanupLocalAvatar(photoUrl: string | null | undefined) {
  if (!photoUrl || !/^\/avatars\/[0-9a-f-]{36}\.(jpg|jpeg|png|webp)$/i.test(photoUrl)) {
    return;
  }
  await unlink(safeUploadPath(photoUrl.slice(1))).catch(() => {});
}

const uuidSchema = z.string().uuid();
const birthDateSchema = z.string().regex(/^\d{4}-\d{2}-\d{2}$/).refine(isValidBirthDate, 'invalid_birth_date');
const registerSchema = z.object({
  displayName: z.string().trim().min(1).max(120),
  email: z.string().trim().email(),
  password: z.string().min(8).max(200)
});
const loginSchema = z.object({
  email: z.string().trim().email(),
  password: z.string().min(1).max(200),
  deviceId: z.string().trim().max(100).optional(),
  deviceName: z.string().trim().max(100).optional(),
  platform: z.enum(['android', 'ios', 'web']).optional(),
  fcmToken: z.string().trim().optional()
});
const loginEmailSchema = z.object({
  email: z.string().trim().email()
});
const familyParamsSchema = z.object({
  familyId: uuidSchema
});
const childParamsSchema = z.object({
  familyId: uuidSchema,
  childId: uuidSchema
});
const memberParamsSchema = z.object({
  familyId: uuidSchema,
  memberUserId: uuidSchema
});
const agreementParamsSchema = z.object({
  agreementId: uuidSchema,
  familyId: uuidSchema
});
const fileParamsSchema = z.object({
  familyId: uuidSchema,
  fileId: uuidSchema
});
const coreCollectionParamsSchema = z.object({
  collection: z.enum(['events', 'expenses', 'agreement_requests']),
  familyId: uuidSchema
});
const createFamilySchema = z.object({
  childName: z.string().trim().min(1).max(80).optional(),
  displayName: z.string().trim().min(1).max(120),
  familyName: z.string().trim().min(1).max(160)
});
const joinFamilySchema = z.object({
  displayName: z.string().trim().min(1).max(120),
  inviteCode: z.string().trim().min(6).max(20)
});
const createChildSchema = z.object({
  birthDate: birthDateSchema.nullable().optional(),
  displayName: z.string().trim().min(1).max(80)
});
const updateChildSchema = z.object({
  birthDate: birthDateSchema.nullable().optional(),
  displayName: z.string().trim().min(1).max(80).optional()
}).refine(
  (d) => d.displayName !== undefined || d.birthDate !== undefined,
  { message: 'at_least_one_field_required' }
);
const updateProfileSchema = z.object({
  avatarId: z.enum(allowedAdultAvatarIds).nullable().optional(),
  displayName: z.string().trim().min(1).max(120).optional(),
  photoUrl: z.string().trim().max(2048).nullable().optional()
}).refine(
  (d) => d.displayName !== undefined || d.avatarId !== undefined || d.photoUrl !== undefined,
  { message: 'at_least_one_field_required' }
);
const createEventSchema = z.object({
  childId: uuidSchema,
  date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
  location: z.string().trim().max(160).optional(),
  notes: z.string().trim().max(500).optional(),
  recurrence: z.enum(['weekly', 'biweekly', 'monthly']).optional(),
  time: z.string().trim().max(20).optional(),
  type: z.enum(['custodia', 'visita', 'entrega', 'evento']).optional(),
  title: z.string().trim().min(1).max(120)
});
const EXPENSE_CATEGORIES = ['colegiatura', 'salud', 'alimentacion', 'ropa', 'transporte', 'actividades', 'otros'] as const;
const createExpenseSchema = z.object({
  amountMXN: z.number().nonnegative().max(1000000),
  childId: uuidSchema,
  description: z.string().trim().min(1).max(240),
  evidenceFileId: uuidSchema.optional(),
  splitPctA: z.number().int().min(1).max(99).optional(),
  category: z.enum(EXPENSE_CATEGORIES).optional(),
  dueDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
  purchaseDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
  notes: z.string().trim().max(1000).optional(),
  isPrivate: z.boolean().optional(),
  suggested: z.boolean().optional()
});
const reviewExpenseSchema = z.object({
  decision: z.enum(['approve', 'reject']),
  reason: z.string().trim().max(500).optional()
});
const attachExpenseEvidenceSchema = z.object({ evidenceFileId: uuidSchema });
const settleExpenseSchema = z.object({
  settlementEvidenceFileId: uuidSchema.optional(),
  settlementNotes: z.string().trim().max(500).optional()
});
const createAgreementSchema = z.object({
  assignedToUserId: uuidSchema,
  childId: uuidSchema,
  description: z.string().trim().min(1).max(1000),
  title: z.string().trim().min(1).max(160),
  type: z.enum(allowedAgreementTypes)
});
const aiChatSchema = z.object({
  childId: uuidSchema.nullable().optional(),
  messages: z.array(z.object({
    content: z.string().trim().min(1).max(2000),
    role: z.enum(['user', 'assistant'])
  })).min(1).max(12)
}).superRefine((input, context) => {
  const totalCharacters = input.messages.reduce((total, message) => total + message.content.length, 0);
  if (totalCharacters > 12000) {
    context.addIssue({
      code: 'custom',
      message: 'AI conversation exceeds the 12000 character limit',
      path: ['messages']
    });
  }
});
const toneCheckSchema = z.object({
  message: z.string().trim().min(1).max(2000)
});
const revenueCatWebhookSchema = z.object({
  event: z.object({
    id: z.string().optional(),
    app_user_id: z.string().optional(),
    entitlement_ids: z.array(z.string()).nullable().optional(),
    event_timestamp_ms: z.number().nullable().optional(),
    expiration_at_ms: z.number().nullable().optional(),
    period_type: z.string().optional(),
    product_id: z.string().optional(),
    store: z.string().optional(),
    subscriber_attributes: z.record(z.string(), z.object({ value: z.string().optional() })).optional(),
    type: z.string()
  })
});

function getAiProviderConfig(): AiProviderConfig {
  return {
    groqBaseUrl: env.GROQ_BASE_URL,
    groqApiKey: env.GROQ_API_KEY,
    groqModel: env.GROQ_MODEL,
    groqTimeoutMs: env.GROQ_REQUEST_TIMEOUT_MS,
    geminiBaseUrl: env.GEMINI_BASE_URL,
    geminiApiKey: env.GEMINI_API_KEY,
    geminiModel: env.GEMINI_MODEL,
    geminiRequestTimeoutMs: env.GEMINI_REQUEST_TIMEOUT_MS,
    geminiMaxAttempts: env.GEMINI_MAX_ATTEMPTS,
    geminiRetryInitialDelayMs: env.GEMINI_RETRY_INITIAL_DELAY_MS,
    geminiRetryMaxDelayMs: env.GEMINI_RETRY_MAX_DELAY_MS,
    geminiTotalTimeoutMs: env.GEMINI_TOTAL_TIMEOUT_MS
  };
}

function buildAgreementAiSystemPrompt() {
  return [
    'Eres el asistente IA de CoParenting MX.',
    'Tu funcion es ayudar a redactar mensajes neutrales, claros y accionables para coordinacion de crianza compartida.',
    'Responde siempre en espanol claro para Mexico.',
    'No des asesoria legal, no diagnostiques salud mental o dinamicas familiares, y no suplantes a un abogado, medico o terapeuta.',
    'Prioriza comunicacion no confrontativa, hechos verificables, propuestas concretas, y opciones de acuerdo.',
    'REGLA ESPECIAL - AGENDAR EVENTOS: Cuando el usuario exprese claramente la intencion de agendar una actividad o evento en el calendario (con fecha, hora y descripcion) y confirme que quiere proceder, al final de tu respuesta incluye EXACTAMENTE este bloque JSON (sin markdown, sin backticks), en una nueva linea:',
    '[EVENTO:{"titulo":"Nombre del evento","fecha":"YYYY-MM-DD","hora":"HH:MM","lugar":"Lugar opcional o null"}]',
    'Solo incluye el bloque [EVENTO] cuando el usuario haya confirmado explicitamente que quiere agendar (ejemplo: "si agenda", "ok agenda", "confirmo", "si procede"). Si solo pregunta o propone, NO incluyas el bloque.',
    'El campo hora debe ser en formato HH:MM de 24 horas. El campo lugar puede ser null si no se menciono.'
  ].filter(Boolean).join(' ');
}

function buildAgreementAiGeminiSystemPrompt() {
  return [
    'Eres el asistente IA de CoParenting MX.',
    'Tu funcion es ayudar a redactar mensajes neutrales, claros y accionables para coordinacion de crianza compartida.',
    'Responde siempre en espanol claro para Mexico.',
    'No des asesoria legal, no diagnostiques salud mental o dinamicas familiares, y no suplantes a un abogado, medico o terapeuta.',
    'Prioriza comunicacion no confrontativa, hechos verificables, propuestas concretas, y opciones de acuerdo.',
    'FORMATO DE RESPUESTA JSON OBLIGATORIO: Devuelve siempre un objeto JSON valido con exactamente las claves "message" (string con tu respuesta clara para el usuario, sin etiquetas [EVENTO:...]) y "eventProposal" (null por defecto).',
    'REGLA ESPECIAL - AGENDAR EVENTOS: Solo llena "eventProposal" como {"title":"Nombre del evento","date":"YYYY-MM-DD","time":"HH:MM" o null,"location":"Lugar opcional" o null} cuando el usuario exprese claramente la intencion de agendar una actividad o evento con fecha, hora y descripcion Y haya confirmado explicitamente que quiere proceder (por ejemplo: "si agenda", "ok agenda", "confirmo", "si procede"). Si solo pregunta o propone, deja "eventProposal": null.'
  ].join(' ');
}

// ─── CUSTODY SCHEMAS ──────────────────────────────────────────────────────────

const custodyArrangementTypeEnum = z.enum(['alternating_weeks', 'fixed_days', '5_2_2_5', 'custom', 'flexible']);
const custodyLegalBasisEnum = z.enum(['judicial', 'voluntary', 'informal']).nullable().optional();

const custodyConfigSchema = z.discriminatedUnion('type', [
  z.object({ type: z.literal('alternating_weeks'), reference_date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/), parent_a_user_id: uuidSchema }),
  z.object({ type: z.literal('5_2_2_5'), reference_date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/), parent_a_user_id: uuidSchema }),
  z.object({
    type: z.literal('fixed_days'),
    parent_a_days: z.array(z.number().int().min(1).max(7)).min(0).max(7),
    parent_b_days: z.array(z.number().int().min(1).max(7)).min(0).max(7)
  }).superRefine((val, ctx) => {
    const aSet = new Set(val.parent_a_days);
    for (const d of val.parent_b_days) {
      if (aSet.has(d)) {
        ctx.addIssue({ code: 'custom', message: `Day ${d} appears in both parent_a_days and parent_b_days`, path: ['parent_b_days'] });
      }
    }
  }),
  z.object({ type: z.literal('custom'), description: z.string().trim().max(500).optional() }),
  z.object({ type: z.literal('flexible') })
]);

const proposeCustodySchema = z.object({
  arrangement_type: custodyArrangementTypeEnum,
  config: z.record(z.string(), z.unknown()).default({}),
  expense_split_pct_a: z.number().int().min(1).max(99).optional(),
  legal_basis: custodyLegalBasisEnum
}).superRefine((val, ctx) => {
  const result = custodyConfigSchema.safeParse({ type: val.arrangement_type, ...val.config });
  if (!result.success) {
    result.error.issues.forEach(issue => ctx.addIssue({ ...issue, path: ['config', ...issue.path] }));
  }
  const handoverIssues = validateHandover(val.config);
  handoverIssues.forEach(i => ctx.addIssue({ code: 'custom', message: i.message, path: ['config', ...i.path] }));
}).transform((val) => ({ ...val, config: normalizeHandover(val.config) }));

const changeRequestSchema = z.object({
  new_arrangement_type: custodyArrangementTypeEnum,
  new_config: z.record(z.string(), z.unknown()).default({}),
  new_expense_split_pct_a: z.number().int().min(1).max(99).nullable().optional(),
  new_legal_basis: custodyLegalBasisEnum
}).superRefine((val, ctx) => {
  const result = custodyConfigSchema.safeParse({ type: val.new_arrangement_type, ...val.new_config });
  if (!result.success) {
    result.error.issues.forEach(issue => ctx.addIssue({ ...issue, path: ['new_config', ...issue.path] }));
  }
  const handoverIssues = validateHandover(val.new_config);
  handoverIssues.forEach(i => ctx.addIssue({ code: 'custom', message: i.message, path: ['new_config', ...i.path] }));
}).transform((val) => ({ ...val, new_config: normalizeHandover(val.new_config) }));

const changeRequestActionSchema = z.object({
  action: z.enum(['approve', 'reject'])
});

const changeRequestParamsSchema = z.object({
  familyId: uuidSchema,
  requestId: uuidSchema
});

const custodySwapParamsSchema = z.object({
  familyId: uuidSchema,
  swapId: uuidSchema
});

const custodyCheckinParamsSchema = z.object({
  familyId: uuidSchema,
  checkinId: uuidSchema
});

const custodySwapCreateSchema = z.object({
  original_date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
  proposed_date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).nullable().optional(),
  reason: z.string().max(500).nullable().optional(),
  expires_at: z.string().datetime({ offset: true }).nullable().optional()
});

const custodySwapRespondSchema = z.object({
  action: z.enum(['accept', 'reject', 'counter_propose']),
  counter_date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
  counter_reason: z.string().max(500).optional()
});

const custodyCheckinSettingsSchema = z.object({
  enabled: z.boolean()
});

const custodyCheckinCreateSchema = z.object({
  checkin_type: z.enum(['arrival', 'departure', 'handover']).default('arrival'),
  note: z.string().max(500).nullable().optional()
});

const custodyHolidayCreateSchema = z.object({
  name: z.string().trim().min(2).max(120),
  start_date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
  end_date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
  // 'user:<uuid>' = por nombre (padre real); parentA/parentB = progenitor A/B del regimen; even_* = regla por anio.
  assigned_to: z.union([
    z.enum(['parentA', 'parentB', 'even_a_odd_b', 'even_b_odd_a']),
    z.string().regex(/^user:[0-9a-fA-F-]{36}$/)
  ]).default('parentA'),
  notes: z.string().trim().max(300).nullable().optional()
});

const custodyHolidayParamsSchema = z.object({
  familyId: uuidSchema,
  holidayId: uuidSchema
});

const biffSwapSchema = z.object({
  message: z.string().trim().min(1).max(500),
  original_date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
  proposed_date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).nullable().optional(),
  child_name: z.string().trim().max(80).optional()
});

// ─── CUSTODY HELPERS ──────────────────────────────────────────────────────────

async function getCustodyCoParents(familyId: string, userId: string) {
  const result = await pool.query<{
    user_id: string; display_name: string; role: FamilyRole; fcm_token: string | null;
  }>(
    `select fm.user_id, u.display_name, fm.role, u.fcm_token
     from family_members fm
     join users u on u.id = fm.user_id
     where fm.family_id = $1 and fm.role in ('payer', 'coParent') and fm.is_active = true`,
    [familyId]
  );

  const self = result.rows.find(r => r.user_id === userId);
  if (!self) throw app.httpErrors.forbidden('coParent_role_required');

  const other = result.rows.find(r => r.user_id !== userId);

  return {
    self: { userId: self.user_id, displayName: self.display_name, fcmToken: self.fcm_token },
    other: { userId: other?.user_id ?? null, displayName: other?.display_name ?? 'Co-progenitor/a', fcmToken: other?.fcm_token ?? null }
  };
}

function notifyOtherParent(familyId: string, userId: string, payload: { title: string; body: string; data?: Record<string, string> }) {
  getCustodyCoParents(familyId, userId)
    .then((co) => sendFcmNotification(co.other.fcmToken, payload))
    .catch(() => {});
}

async function sendFcmNotification(fcmToken: string | null, payload: { title: string; body: string; data?: Record<string, string> }): Promise<void> {
  if (!fcmToken) return;

  const accessToken = await getFcmAccessToken();
  if (!accessToken) {
    console.warn('[fcm-v1] Omitiendo push: no se pudo obtener accessToken OAuth2');
    return;
  }

  try {
    const res = await fetch(`https://fcm.googleapis.com/v1/projects/${env.FIREBASE_PROJECT_ID}/messages:send`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${accessToken}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        message: {
          token: fcmToken,
          notification: {
            title: payload.title,
            body: payload.body
          },
          data: payload.data ?? {},
          android: {
            priority: 'high',
            notification: {
              channel_id: 'coparenting_alerts',
              notification_priority: 'PRIORITY_HIGH',
              default_sound: true
            }
          }
        }
      })
    });

    if (!res.ok) {
      const errorText = await res.text().catch(() => '');
      console.error(`[fcm-v1] Error al enviar push (HTTP ${res.status}):`, errorText);

      // Si el token fue revocado o la app fue desinstalada (UNREGISTERED / NOT_FOUND), autolimpieza en BD
      if (res.status === 404 || errorText.includes('UNREGISTERED') || errorText.includes('NOT_FOUND') || (errorText.includes('INVALID_ARGUMENT') && errorText.includes('registration token'))) {
        await runAsSystem(async () => {
            await pool.query('update users set fcm_token = null, fcm_token_updated_at = now() where fcm_token = $1', [fcmToken]);
                    await pool.query('update user_devices set fcm_token = null, last_active_at = now() where fcm_token = $1', [fcmToken]);
        });
        console.info(`[fcm-v1] Token FCM revocado/inválido limpiado automáticamente de la base de datos.`);
      }
    }
  } catch (err) {
    console.error('[fcm-v1] Excepción de red enviando push:', err);
  }
}

async function sendFcmTopicNotification(familyId: string, payload: { title: string; body: string }): Promise<void> {
  const accessToken = await getFcmAccessToken();
  if (!accessToken) {
    console.warn('[fcm-v1-topic] Omitiendo push de tópico: no se pudo obtener accessToken OAuth2');
    return;
  }

  try {
    const res = await fetch(`https://fcm.googleapis.com/v1/projects/${env.FIREBASE_PROJECT_ID}/messages:send`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${accessToken}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        message: {
          topic: `family_${familyId}`,
          notification: {
            title: payload.title,
            body: payload.body
          }
        }
      })
    });

    if (!res.ok) {
      const errorText = await res.text().catch(() => '');
      console.error(`[fcm-v1-topic] Error al enviar push por tópico (HTTP ${res.status}):`, errorText);
    }
  } catch (err) {
    console.error('[fcm-v1-topic] Excepción de red enviando push por tópico:', err);
  }
}
