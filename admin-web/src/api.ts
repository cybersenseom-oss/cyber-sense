export const API_BASE = (import.meta.env.VITE_API_BASE_URL || "/api/v1").replace(/\/$/, "");

export type UserPublic = {
  id: string;
  full_name: string;
  email: string;
  country_code: string;
  phone_national: string;
  phone_e164: string;
  role: "user" | "admin" | string;
  is_active: boolean;
  is_banned: boolean;
  is_verified: boolean;
  privacy_accepted: boolean;
  created_at: string;
  last_login_at: string | null;
};

export type UserStats = {
  total: number;
  active: number;
  banned: number;
  inactive: number;
  verified: number;
  unverified: number;
  new_7d: number;
};

export type UserList = {
  items: UserPublic[];
  total: number;
  page: number;
  page_size: number;
};

export type AuditItem = {
  id: string;
  actor_user_id: string | null;
  action: string;
  target_type: string;
  target_id: string;
  metadata: Record<string, unknown>;
  created_at: string;
};

export type TipItem = {
  id: string;
  title: string;
  body: string;
  language: string;
  created_at: string;
  updated_at: string | null;
};

export type TipList = {
  items: TipItem[];
};

export type ManualNewsItem = {
  id: string;
  title: string;
  description: string;
  source_type: string;
  source_name: string;
  published_at: string | null;
};

export type ManualNewsList = {
  items: ManualNewsItem[];
  page: number;
  limit: number;
  total: number;
};

export type ApiError = {
  status: number;
  code: string;
  message: string;
};

const ACCESS = "cs_cp_access";
const REFRESH = "cs_cp_refresh";
const DEVICE = "Cyber Sense CP";

export function getAccess(): string | null {
  return sessionStorage.getItem(ACCESS);
}

export function getRefresh(): string | null {
  return sessionStorage.getItem(REFRESH);
}

export function setTokens(access?: string | null, refresh?: string | null): void {
  if (access) sessionStorage.setItem(ACCESS, access);
  else sessionStorage.removeItem(ACCESS);
  if (refresh) sessionStorage.setItem(REFRESH, refresh);
  else sessionStorage.removeItem(REFRESH);
}

export function clearTokens(): void {
  sessionStorage.removeItem(ACCESS);
  sessionStorage.removeItem(REFRESH);
}

let onUnauthorized: (() => void) | null = null;

export function setOnUnauthorized(handler: (() => void) | null): void {
  onUnauthorized = handler;
}

function expireSession(): void {
  clearTokens();
  onUnauthorized?.();
}

function envelope(data: unknown): { code: string; message: string } {
  if (data && typeof data === "object" && "detail" in data) {
    const detail = (data as { detail: unknown }).detail;
    if (detail && typeof detail === "object") {
      const row = detail as { code?: string; message?: string };
      return { code: row.code || "ERROR", message: row.message || "Request failed" };
    }
    if (typeof detail === "string") return { code: "ERROR", message: detail };
  }
  return { code: "ERROR", message: "Request failed" };
}

async function raw(path: string, init: RequestInit, token: string | null): Promise<Response> {
  const headers = new Headers(init.headers);
  headers.set("Accept", "application/json");
  if (init.body && !headers.has("Content-Type")) headers.set("Content-Type", "application/json");
  headers.set("X-Device-Name", DEVICE);
  if (token) headers.set("Authorization", `Bearer ${token}`);
  return fetch(`${API_BASE}${path}`, { ...init, headers });
}

async function refreshAccess(): Promise<string | null> {
  const refresh = getRefresh();
  if (!refresh) return null;
  const response = await raw("/auth/refresh", { method: "POST", body: JSON.stringify({ refresh_token: refresh }) }, null);
  if (!response.ok) {
    expireSession();
    return null;
  }
  const body = (await response.json()) as { access_token?: string; refresh_token?: string };
  setTokens(body.access_token, body.refresh_token || refresh);
  return body.access_token || null;
}

export async function api<T>(path: string, init: RequestInit = {}, auth = true): Promise<T> {
  let token = auth ? getAccess() : null;
  let response = await raw(path, init, token);
  if (auth && response.status === 401) {
    token = await refreshAccess();
    if (!token) {
      expireSession();
      const err: ApiError = { status: 401, code: "UNAUTHORIZED", message: "Session expired. Sign in again." };
      throw err;
    }
    response = await raw(path, init, token);
    if (response.status === 401) {
      expireSession();
      const err: ApiError = { status: 401, code: "UNAUTHORIZED", message: "Session expired. Sign in again." };
      throw err;
    }
  }
  if (response.status === 204) return undefined as T;
  const data = response.headers.get("content-type")?.includes("json") ? await response.json() : null;
  if (!response.ok) {
    const parsed = envelope(data);
    const err: ApiError = { status: response.status, code: parsed.code, message: parsed.message };
    throw err;
  }
  return data as T;
}

export function isApiError(value: unknown): value is ApiError {
  return Boolean(value && typeof value === "object" && "status" in value && "message" in value);
}

export function errorMessage(error: unknown): string {
  if (isApiError(error)) {
    const text = error.message || "";
    if (
      error.status >= 500 &&
      (text.toLowerCase().includes("cloudflare") ||
        text.toLowerCase().includes("origin web server") ||
        text.toLowerCase().includes("bad gateway"))
    ) {
      return "The code could not be sent. Try again.";
    }
    return text || "Request failed";
  }
  if (error instanceof TypeError) return "Network error. Check your connection.";
  if (error instanceof Error) return error.message;
  return "Something went wrong";
}
