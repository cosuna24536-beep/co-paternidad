/**
 * Expiración de una solicitud de intercambio de custodia.
 * - Si el cliente manda expires_at (hora local de la app, ya convertida a ISO), se usa
 *   siempre que sea futura y no pase de 48 h después del día pedido.
 * - Si no (clientes viejos) o no es válida: 24 h antes de la medianoche UTC del día pedido;
 *   si eso ya pasó, now + 4 h. Devuelve null si el día pedido ya pasó.
 */
export function resolveSwapExpiry(
  originalDate: string,
  clientExpiresAt: string | null | undefined,
  now: Date = new Date()
): Date | null {
  const originalDateObj = new Date(`${originalDate}T00:00:00Z`);

  if (clientExpiresAt) {
    const client = new Date(clientExpiresAt);
    const maxMs = originalDateObj.getTime() + 48 * 60 * 60 * 1000;
    if (!Number.isNaN(client.getTime()) && client > now && client.getTime() <= maxMs) {
      return client;
    }
  }

  const expiresAt = new Date(originalDateObj.getTime() - 24 * 60 * 60 * 1000);
  if (expiresAt > now) return expiresAt;
  if (originalDateObj < new Date(now.toISOString().slice(0, 10) + 'T00:00:00Z')) return null;
  return new Date(now.getTime() + 4 * 60 * 60 * 1000);
}
