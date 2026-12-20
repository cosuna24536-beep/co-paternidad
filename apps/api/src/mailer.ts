import { randomUUID } from 'node:crypto';
import { lookup } from 'node:dns/promises';
import { connect as netConnect, type Socket } from 'node:net';
import { connect as tlsConnect } from 'node:tls';

import { env } from './config.js';

// Cliente SMTP mínimo (sin dependencias nuevas) para el correo de
// restablecimiento. Soporta TLS implícito (465, Hostinger) y STARTTLS (587).
// Nunca registra credenciales ni el contenido del mensaje.

export type SendEmailResult =
  | { messageId: string; sent: true }
  | { reason: string; sent: false };

function encodeHeader(value: string): string {
  return `=?UTF-8?B?${Buffer.from(value, 'utf8').toString('base64')}?=`;
}

function base64Block(value: string): string {
  return Buffer.from(value, 'utf8')
    .toString('base64')
    .replace(/(.{76})/g, '$1\r\n');
}

class SmtpSession {
  private buffer = '';
  private lines: string[] = [];
  private waiters: Array<{
    reject: (error: Error) => void;
    resolve: (line: string) => void;
  }> = [];

  constructor(private socket: Socket) {
    this.attach(socket);
  }

  private attach(socket: Socket) {
    this.socket = socket;
    socket.setEncoding('utf8');
    socket.on('data', (chunk: string) => {
      this.buffer += chunk;
      let index = this.buffer.indexOf('\r\n');
      while (index >= 0) {
        const line = this.buffer.slice(0, index);
        this.buffer = this.buffer.slice(index + 2);
        const waiter = this.waiters.shift();
        if (waiter) {
          waiter.resolve(line);
        } else {
          // Respuestas multilínea pueden llegar en un solo chunk antes de
          // que readLine registre el siguiente waiter: se encolan.
          this.lines.push(line);
        }
        index = this.buffer.indexOf('\r\n');
      }
    });
    socket.on('error', (error) => {
      for (const waiter of this.waiters.splice(0)) {
        waiter.reject(error);
      }
    });
  }

  upgradeToTls(host: string): Promise<void> {
    return new Promise((resolve, reject) => {
      const secure = tlsConnect(
        { servername: host, socket: this.socket },
        () => resolve()
      );
      secure.once('error', reject);
      this.socket.removeAllListeners('data');
      this.attach(secure);
    });
  }

  private readLine(): Promise<string> {
    const queued = this.lines.shift();
    if (queued !== undefined) {
      return Promise.resolve(queued);
    }
    return new Promise((resolve, reject) => {
      this.waiters.push({ reject, resolve });
    });
  }

  async readResponse(): Promise<{ code: number; text: string }> {
    let line = await this.readLine();
    const code = Number(line.slice(0, 3));
    let text = line;
    // Respuestas multilínea: "250-..." hasta "250 ..."
    while (line.length > 3 && line[3] === '-') {
      line = await this.readLine();
      text += `\n${line}`;
    }
    return { code, text };
  }

  async command(command: string, expected: number[]): Promise<string> {
    this.socket.write(`${command}\r\n`);
    const response = await this.readResponse();
    if (!expected.includes(response.code)) {
      throw new Error(`smtp_unexpected_${response.code}`);
    }
    return response.text;
  }

  writeRaw(data: string) {
    this.socket.write(data);
  }

  close() {
    this.socket.end();
    this.socket.destroy();
  }
}

export async function sendEmail(input: {
  html: string;
  subject: string;
  text: string;
  to: string;
}): Promise<SendEmailResult> {
  const host = env.SMTP_HOST;
  const user = env.SMTP_USER;
  const pass = env.SMTP_PASS;
  const port = env.SMTP_PORT;

  if (!host || !user || !pass) {
    return { reason: 'smtp_not_configured', sent: false };
  }

  const fromAddress = env.SMTP_FROM || user;
  const messageId = `<${randomUUID()}@coparentingmx.caalisolutions.com>`;
  const boundary = `coparenting-${randomUUID()}`;
  const message = [
    `From: CoParenting MX <${fromAddress}>`,
    `To: <${input.to}>`,
    `Subject: ${encodeHeader(input.subject)}`,
    `Date: ${new Date().toUTCString()}`,
    `Message-ID: ${messageId}`,
    'MIME-Version: 1.0',
    `Content-Type: multipart/alternative; boundary="${boundary}"`,
    '',
    `--${boundary}`,
    'Content-Type: text/plain; charset=UTF-8',
    'Content-Transfer-Encoding: base64',
    '',
    base64Block(input.text),
    `--${boundary}`,
    'Content-Type: text/html; charset=UTF-8',
    'Content-Transfer-Encoding: base64',
    '',
    base64Block(input.html),
    `--${boundary}--`,
    ''
  ].join('\r\n');

  // IPv4 explícito: el DNS puede devolver IPv6 primero y el servidor no
  // tiene salida IPv6 (timeout de 15 s observado en staging 2026-12-20).
  const { address } = await lookup(host, { family: 4 }).catch(() => ({
    address: host
  }));
  const socket: Socket =
    port === 465
      ? tlsConnect({ host: address, port, servername: host })
      : netConnect({ host: address, port });
  socket.setTimeout(15_000, () => socket.destroy(new Error('smtp_timeout')));

  const session = new SmtpSession(socket);

  try {
    const greeting = await session.readResponse();
    if (greeting.code !== 220) {
      throw new Error(`smtp_unexpected_${greeting.code}`);
    }
    await session.command('EHLO coparentingmx.caalisolutions.com', [250]);
    if (port !== 465) {
      await session.command('STARTTLS', [220]);
      await session.upgradeToTls(host);
      await session.command('EHLO coparentingmx.caalisolutions.com', [250]);
    }
    await session.command('AUTH LOGIN', [334]);
    await session.command(Buffer.from(user, 'utf8').toString('base64'), [334]);
    await session.command(Buffer.from(pass, 'utf8').toString('base64'), [235]);
    await session.command(`MAIL FROM:<${fromAddress}>`, [250]);
    await session.command(`RCPT TO:<${input.to}>`, [250, 251]);
    await session.command('DATA', [354]);
    session.writeRaw(`${message.replace(/^\./gm, '..')}\r\n.\r\n`);
    const accepted = await session.readResponse();
    if (accepted.code !== 250) {
      throw new Error(`smtp_unexpected_${accepted.code}`);
    }
    await session.command('QUIT', [221]).catch(() => {});
    return { messageId, sent: true };
  } catch (error) {
    return {
      reason: error instanceof Error ? error.message : 'smtp_error',
      sent: false
    };
  } finally {
    session.close();
  }
}
