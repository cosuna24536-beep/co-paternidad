import { createHash, randomBytes } from 'node:crypto';

// Lógica pura del restablecimiento de contraseña (P1 2026-12-20).
// El token en claro solo viaja en el correo; en BD se guarda su SHA-256.

export const PASSWORD_RESET_GENERIC_RESPONSE = {
  accepted: true,
  message:
    'Si el correo está registrado, te enviamos un enlace para restablecer tu contraseña.'
} as const;

export function generateResetToken(): string {
  return randomBytes(32).toString('base64url');
}

export function hashResetToken(token: string): string {
  return createHash('sha256').update(token, 'utf8').digest('hex');
}

export function resetTokenExpiry(now: Date, ttlMinutes: number): Date {
  return new Date(now.getTime() + ttlMinutes * 60_000);
}

export type ResetTokenRow = {
  expires_at: Date;
  used_at: Date | null;
};

export function isResetTokenUsable(
  row: ResetTokenRow | null | undefined,
  now: Date
): boolean {
  if (!row || row.used_at) {
    return false;
  }
  return row.expires_at.getTime() > now.getTime();
}

function escapeHtml(value: string): string {
  return value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
}

export function buildPasswordResetEmail(input: {
  displayName: string;
  resetUrl: string;
  ttlMinutes: number;
}): { html: string; subject: string; text: string } {
  const subject = 'Restablece tu contraseña de CoParenting MX';
  const text = [
    `Hola ${input.displayName}:`,
    '',
    'Recibimos una solicitud para restablecer la contraseña de tu cuenta de CoParenting MX.',
    `Abre este enlace para crear una contraseña nueva (vence en ${input.ttlMinutes} minutos y solo se puede usar una vez):`,
    '',
    input.resetUrl,
    '',
    'Si no fuiste tú, ignora este correo: tu contraseña actual seguirá funcionando.',
    '',
    'CoParenting MX'
  ].join('\n');
  const html = [
    '<div style="font-family:-apple-system,Segoe UI,Roboto,sans-serif;color:#0b1c30;line-height:1.6">',
    `<p>Hola ${escapeHtml(input.displayName)}:</p>`,
    '<p>Recibimos una solicitud para restablecer la contraseña de tu cuenta de <strong>CoParenting MX</strong>.</p>',
    `<p><a href="${escapeHtml(input.resetUrl)}" style="display:inline-block;background:#0058be;color:#fff;padding:12px 20px;border-radius:8px;text-decoration:none;font-weight:600">Crear contraseña nueva</a></p>`,
    `<p>El enlace vence en ${input.ttlMinutes} minutos y solo se puede usar una vez.</p>`,
    '<p>Si no fuiste tú, ignora este correo: tu contraseña actual seguirá funcionando.</p>',
    '<p>CoParenting MX</p>',
    '</div>'
  ].join('\n');

  return { html, subject, text };
}
