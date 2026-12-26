import type { AdminApiAdapter } from './apiContract';

/**
 * HTTP Backend Integration Stub (NOT ACTIVE).
 *
 * When backend endpoints are ready (see docs/izi-greenfield-backend-blueprint.md),
 * fill in the fetch calls below using `VITE_API_BASE_URL` and switch the export
 * in `src/services/index.ts`.
 */
export const API_BASE_URL =
  (import.meta as unknown as { env?: Record<string, string> }).env?.VITE_API_BASE_URL ??
  'https://admin-api.hazirol.az/admin/v1';

export function buildAdminHeaders(accessToken?: string, idempotencyKey?: string): HeadersInit {
  return {
    'Content-Type': 'application/json',
    'Accept-Language': 'az',
    'X-Request-Id': crypto.randomUUID(),
    ...(accessToken ? { Authorization: `Bearer ${accessToken}` } : {}),
    ...(idempotencyKey ? { 'Idempotency-Key': idempotencyKey } : {}),
  };
}

export const httpAdminApiStub: Pick<AdminApiAdapter, 'mode'> & Record<string, unknown> = {
  mode: 'http',
  note: `Ready to connect to ${API_BASE_URL}. Replace mockAdminApi in src/services/index.ts once backend endpoints are live.`,
};
