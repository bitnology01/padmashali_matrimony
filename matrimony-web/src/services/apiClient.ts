import type { UserRole } from '../types/models';

export class ApiException extends Error {
  statusCode?: number;
  constructor(message: string, statusCode?: number) {
    super(message);
    this.name = 'ApiException';
    this.statusCode = statusCode;
  }
}

const KEY_ACCESS_TOKEN = 'client_web_access_token';
const KEY_REFRESH_TOKEN = 'client_web_refresh_token';
const KEY_USERNAME = 'client_web_username';
const KEY_ROLE = 'client_web_role';
const KEY_USER_ID = 'client_web_user_id';

const DEFAULT_BASE_URL =
  (import.meta.env.VITE_API_BASE_URL as string | undefined)?.trim() ||
  'https://padmashali-matrimony-z85v.onrender.com';

class ClientApiClient {
  baseUrl = DEFAULT_BASE_URL.replace(/\/+$/, '');
  accessToken: string | null = localStorage.getItem(KEY_ACCESS_TOKEN);
  refreshToken: string | null = localStorage.getItem(KEY_REFRESH_TOKEN);
  username: string | null = localStorage.getItem(KEY_USERNAME);
  role: UserRole | null =
    (localStorage.getItem(KEY_ROLE) as UserRole | null) || null;
  userId: number | null = localStorage.getItem(KEY_USER_ID)
    ? Number(localStorage.getItem(KEY_USER_ID))
    : null;
  requiresConsent = false;
  onSessionExpired?: (message: string) => void;
  private refreshPromise: Promise<UserRole | null> | null = null;

  get hasSavedSession(): boolean {
    return Boolean(this.refreshToken && this.role);
  }

  private saveSession(params: {
    accessToken: string;
    refreshToken: string;
    username: string;
    role: UserRole;
    userId: number;
  }) {
    this.accessToken = params.accessToken;
    this.refreshToken = params.refreshToken;
    this.username = params.username;
    this.role = params.role;
    this.userId = params.userId;
    localStorage.setItem(KEY_ACCESS_TOKEN, params.accessToken);
    localStorage.setItem(KEY_REFRESH_TOKEN, params.refreshToken);
    localStorage.setItem(KEY_USERNAME, params.username);
    localStorage.setItem(KEY_ROLE, params.role);
    localStorage.setItem(KEY_USER_ID, String(params.userId));
  }

  clearSession() {
    this.accessToken = null;
    this.refreshToken = null;
    this.username = null;
    this.role = null;
    this.userId = null;
    this.requiresConsent = false;
    localStorage.removeItem(KEY_ACCESS_TOKEN);
    localStorage.removeItem(KEY_REFRESH_TOKEN);
    localStorage.removeItem(KEY_USERNAME);
    localStorage.removeItem(KEY_ROLE);
    localStorage.removeItem(KEY_USER_ID);
  }

  private buildUrl(path: string, query?: Record<string, unknown>): string {
    const normalized = path.startsWith('/') ? path : `/${path}`;
    const url = new URL(`${this.baseUrl}${normalized}`);
    if (query) {
      Object.entries(query).forEach(([k, v]) => {
        if (v !== undefined && v !== null && String(v) !== '') {
          url.searchParams.set(k, String(v));
        }
      });
    }
    return url.toString();
  }

  private async extractError(resp: Response): Promise<string> {
    try {
      const data = await resp.json();
      if (data && typeof data === 'object' && 'detail' in data) {
        const d = (data as { detail: unknown }).detail;
        if (typeof d === 'string') return d;
        if (Array.isArray(d)) return d.map(String).join(', ');
      }
    } catch {
      // ignore parse failure
    }
    return `Request failed (${resp.status})`;
  }

  async login(username: string, password: string): Promise<UserRole> {
    const resp = await fetch(this.buildUrl('/api/auth/login'), {
      method: 'POST',
      headers: {
        Accept: 'application/json',
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ username, password }),
    });
    if (!resp.ok) {
      throw new ApiException(await this.extractError(resp), resp.status);
    }
    const map = (await resp.json()) as Record<string, unknown>;
    const roleStr = String(map.role || '').toUpperCase();
    if (roleStr !== 'BRIDE' && roleStr !== 'GROOM') {
      throw new ApiException(
        'Please use a Bride or Groom account to sign in.',
        403
      );
    }
    const role = roleStr as UserRole;
    this.requiresConsent = map.requires_consent === true;
    this.saveSession({
      accessToken: String(map.access_token),
      refreshToken: String(map.refresh_token),
      username,
      role,
      userId: Number(map.user_id),
    });
    return role;
  }

  async tryRefreshSession(): Promise<UserRole | null> {
    if (!this.refreshToken) return null;
    if (this.refreshPromise) return this.refreshPromise;

    this.refreshPromise = (async () => {
      try {
        const resp = await fetch(this.buildUrl('/api/auth/refresh'), {
          method: 'POST',
          headers: {
            Accept: 'application/json',
            'Content-Type': 'application/json',
          },
          body: JSON.stringify({ refresh_token: this.refreshToken }),
        });
        if (resp.ok) {
          const map = (await resp.json()) as Record<string, unknown>;
          const roleStr = String(map.role || '').toUpperCase();
          if (roleStr !== 'BRIDE' && roleStr !== 'GROOM') {
            this.clearSession();
            return null;
          }
          const role = roleStr as UserRole;
          this.requiresConsent = map.requires_consent === true;
          this.saveSession({
            accessToken: String(map.access_token),
            refreshToken: String(map.refresh_token),
            username: this.username || '',
            role,
            userId: Number(map.user_id),
          });
          return role;
        }
        if (resp.status === 401 || resp.status === 403) {
          this.clearSession();
          return null;
        }
        return this.role;
      } catch {
        return this.role;
      } finally {
        this.refreshPromise = null;
      }
    })();

    return this.refreshPromise;
  }

  async acceptTerms(): Promise<void> {
    await this.post('/api/auth/accept-terms');
    this.requiresConsent = false;
  }

  async getPublicLegal(): Promise<Record<string, unknown>> {
    const resp = await fetch(this.buildUrl('/api/public/legal'), {
      headers: { Accept: 'application/json' },
    });
    if (!resp.ok) {
      throw new ApiException(await this.extractError(resp), resp.status);
    }
    return (await resp.json()) as Record<string, unknown>;
  }

  async logout(): Promise<void> {
    try {
      if (this.accessToken) {
        await fetch(this.buildUrl('/api/auth/logout'), {
          method: 'POST',
          headers: {
            Accept: 'application/json',
            Authorization: `Bearer ${this.accessToken}`,
          },
        });
      }
    } catch {
      // ignore network error on logout
    } finally {
      this.clearSession();
    }
  }

  async verifySession(): Promise<void> {
    if (!this.accessToken) return;
    try {
      await this.get('/api/auth/session');
    } catch (e) {
      if (e instanceof ApiException && e.statusCode === 404) {
        try {
          await this.get('/api/profiles/me');
        } catch {
          // handled by request
        }
      }
    }
  }

  private async request<T>(
    method: string,
    path: string,
    opts?: {
      body?: unknown;
      query?: Record<string, unknown>;
      retryOn401?: boolean;
      notifyOn401?: boolean;
    }
  ): Promise<T> {
    const retryOn401 = opts?.retryOn401 ?? true;
    const notifyOn401 = opts?.notifyOn401 ?? true;

    const doFetch = () => {
      const headers: Record<string, string> = { Accept: 'application/json' };
      if (opts?.body !== undefined) headers['Content-Type'] = 'application/json';
      if (this.accessToken) headers.Authorization = `Bearer ${this.accessToken}`;
      return fetch(this.buildUrl(path, opts?.query), {
        method,
        headers,
        body: opts?.body !== undefined ? JSON.stringify(opts.body) : undefined,
      });
    };

    let resp = await doFetch();
    if (resp.status === 401 && retryOn401 && this.refreshToken) {
      const refreshed = await this.tryRefreshSession();
      if (refreshed) {
        resp = await doFetch();
      }
    }

    if (resp.ok) {
      const text = await resp.text();
      return (text ? JSON.parse(text) : {}) as T;
    }

    const msg = await this.extractError(resp);
    if (resp.status === 401 && notifyOn401) {
      this.clearSession();
      this.onSessionExpired?.(
        msg || 'Your session has been logged out. Please login again.'
      );
    }
    throw new ApiException(msg, resp.status);
  }

  get<T = unknown>(path: string, query?: Record<string, unknown>) {
    return this.request<T>('GET', path, { query });
  }

  post<T = unknown>(path: string, body?: unknown, query?: Record<string, unknown>) {
    return this.request<T>('POST', path, { body, query });
  }

  patch<T = unknown>(path: string, body?: unknown, query?: Record<string, unknown>) {
    return this.request<T>('PATCH', path, { body, query });
  }

  del<T = unknown>(path: string, query?: Record<string, unknown>) {
    return this.request<T>('DELETE', path, { query });
  }

  async uploadImage(
    method: 'POST' | 'PUT',
    path: string,
    blob: Blob,
    filename: string
  ): Promise<Record<string, unknown>> {
    const doUpload = () => {
      const form = new FormData();
      form.append('file', blob, filename);
      const headers: Record<string, string> = {};
      if (this.accessToken) headers.Authorization = `Bearer ${this.accessToken}`;
      return fetch(this.buildUrl(path), {
        method,
        headers,
        body: form,
      });
    };

    let resp = await doUpload();
    if (resp.status === 401 && this.refreshToken) {
      const refreshed = await this.tryRefreshSession();
      if (refreshed) {
        resp = await doUpload();
      }
    }

    if (resp.ok) {
      return (await resp.json()) as Record<string, unknown>;
    }
    const msg = await this.extractError(resp);
    if (resp.status === 401) {
      this.clearSession();
      this.onSessionExpired?.(msg);
    }
    throw new ApiException(msg, resp.status);
  }

  async downloadReceiptPdf(paymentId: number): Promise<Blob> {
    const doFetch = () => {
      const headers: Record<string, string> = {};
      if (this.accessToken) headers.Authorization = `Bearer ${this.accessToken}`;
      return fetch(this.buildUrl(`/api/payments/${paymentId}/receipt`), {
        method: 'GET',
        headers,
      });
    };

    let resp = await doFetch();
    if (resp.status === 401 && this.refreshToken) {
      const refreshed = await this.tryRefreshSession();
      if (refreshed) {
        resp = await doFetch();
      }
    }

    if (resp.ok) {
      return await resp.blob();
    }
    const msg = await this.extractError(resp);
    throw new ApiException(msg, resp.status);
  }
}

export const apiClient = new ClientApiClient();
