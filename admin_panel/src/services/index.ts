import { mockAdminApi } from './mockAdminApi';
import type { AdminApiAdapter } from './apiContract';

/**
 * Single switch point for backend integration.
 *
 * Currently: `mockAdminApi` (zero backend calls, localStorage persistence).
 * Later: import `httpAdminApi` implementing `AdminApiAdapter` and replace below.
 */
export const adminApi: AdminApiAdapter = mockAdminApi;
export type { AdminApiAdapter } from './apiContract';
