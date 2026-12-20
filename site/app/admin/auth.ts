"use client";

/**
 * Yönetim paneli kimlik akışı.
 *
 * Not: panel statik olarak yayınlandığı için bu katman tarayıcıda çalışır.
 * Sunucu tarafı hazır olduğunda aynı fonksiyon imzaları /v1/admin/auth/*
 * uçlarına taşınmalı; parola ve TOTP sırrı o zaman sunucuda kalır.
 */

import { derivePassword, randomSecret, randomToken, sha256Hex, verifyTotp } from "../../lib/totp";

/** Yönetici kayıt anahtarının SHA-256 özeti. Düz metin paket içinde tutulmaz. */
const REGISTER_KEY_SHA256 = "01cbf811258eb34daad4f4b83082b208c1f45460a50d35dfaa3cdcc421fcc7ee";

const ACCOUNT_KEY = "ws-admin-account";
const DEVICE_KEY = "ws-admin-device";
const SESSION_KEY = "ws-admin-session";
const AUTH_LOG_KEY = "ws-admin-auth-log";

export const SESSION_TTL_MS = 30 * 60 * 1000;
const MAX_ATTEMPTS = 5;
const LOCK_MS = 5 * 60 * 1000;

export type AdminAccount = {
  name: string;
  email: string;
  passwordHash: string;
  salt: string;
  totpSecret: string;
  backupCodeHashes: string[];
  createdAt: string;
  deviceId: string;
  deviceLabel: string;
  lastLoginAt?: string;
};

type StoredAccount = AdminAccount & {
  failedAttempts: number;
  lockedUntil?: number;
};

export type AdminSession = {
  token: string;
  email: string;
  deviceId: string;
  startedAt: number;
  expiresAt: number;
};

export type AuthEvent = {
  at: string;
  kind: "register" | "login" | "login-failed" | "logout" | "device-reset";
  detail: string;
};

function readJson<T>(storage: Storage | null, key: string): T | null {
  if (!storage) return null;
  try {
    const raw = storage.getItem(key);
    return raw ? (JSON.parse(raw) as T) : null;
  } catch {
    return null;
  }
}

function writeJson(storage: Storage | null, key: string, value: unknown): void {
  if (!storage) return;
  try {
    storage.setItem(key, JSON.stringify(value));
  } catch {
    // Depolama kapalıysa oturum bu sekmede tutulmaz.
  }
}

function local(): Storage | null {
  try {
    return window.localStorage;
  } catch {
    return null;
  }
}

function sessionStore(): Storage | null {
  try {
    return window.sessionStorage;
  } catch {
    return null;
  }
}

export function deviceLabel(): string {
  const ua = typeof navigator === "undefined" ? "" : navigator.userAgent;
  const platform = /Android/i.test(ua)
    ? "Android"
    : /iPhone|iPad|iPod/i.test(ua)
      ? "iOS"
      : /Mac OS X/i.test(ua)
        ? "macOS"
        : /Windows/i.test(ua)
          ? "Windows"
          : "Bilinmeyen cihaz";
  const browser = /Edg\//i.test(ua)
    ? "Edge"
    : /Chrome\//i.test(ua)
      ? "Chrome"
      : /Safari\//i.test(ua)
        ? "Safari"
        : /Firefox\//i.test(ua)
          ? "Firefox"
          : "Tarayıcı";
  return `${platform} · ${browser}`;
}

/** Bu tarayıcıya ait kalıcı cihaz kimliği; ilk çağrıda üretilir. */
export function currentDeviceId(): string {
  const store = local();
  const existing = store?.getItem(DEVICE_KEY);
  if (existing) return existing;
  const id = randomToken(16);
  try {
    store?.setItem(DEVICE_KEY, id);
  } catch {
    // yoksay
  }
  return id;
}

export function loadAccount(): StoredAccount | null {
  return readJson<StoredAccount>(local(), ACCOUNT_KEY);
}

function saveAccount(account: StoredAccount): void {
  writeJson(local(), ACCOUNT_KEY, account);
}

export function accountExists(): boolean {
  return Boolean(loadAccount());
}

export function logAuthEvent(kind: AuthEvent["kind"], detail: string): void {
  const store = local();
  const events = readJson<AuthEvent[]>(store, AUTH_LOG_KEY) ?? [];
  events.unshift({ at: new Date().toISOString(), kind, detail });
  writeJson(store, AUTH_LOG_KEY, events.slice(0, 30));
}

export function authEvents(): AuthEvent[] {
  return readJson<AuthEvent[]>(local(), AUTH_LOG_KEY) ?? [];
}

export async function registerKeyValid(key: string): Promise<boolean> {
  const digest = await sha256Hex(key.trim());
  return digest === REGISTER_KEY_SHA256;
}

export function generateBackupCodes(count = 8): string[] {
  const codes: string[] = [];
  for (let i = 0; i < count; i += 1) {
    const raw = randomToken(5).slice(0, 8).toUpperCase();
    codes.push(`${raw.slice(0, 4)}-${raw.slice(4, 8)}`);
  }
  return codes;
}

export async function hashBackupCodes(codes: string[]): Promise<string[]> {
  return Promise.all(codes.map((code) => sha256Hex(code.trim().toUpperCase())));
}

export type RegisterInput = {
  name: string;
  email: string;
  password: string;
  registerKey: string;
};

export type RegisterResult =
  | { ok: true; totpSecret: string; backupCodes: string[] }
  | { ok: false; error: string };

/** Hesabı ve TOTP sırrını oluşturur; cihaz bu anda yetkilendirilir. */
export async function createAccount(input: RegisterInput): Promise<RegisterResult> {
  if (loadAccount()) {
    return { ok: false, error: "Bu tarayıcıda kayıtlı bir yönetici hesabı var. Giriş yap." };
  }
  if (!(await registerKeyValid(input.registerKey))) {
    return { ok: false, error: "Yönetici kayıt anahtarı geçersiz." };
  }
  const email = input.email.trim().toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    return { ok: false, error: "Geçerli bir e-posta adresi gir." };
  }
  if (input.password.length < 10) {
    return { ok: false, error: "Parola en az 10 karakter olmalı." };
  }
  if (!/[A-Z]/.test(input.password) || !/[a-z]/.test(input.password) || !/\d/.test(input.password)) {
    return { ok: false, error: "Parola büyük harf, küçük harf ve rakam içermeli." };
  }

  const { hash, salt } = await derivePassword(input.password);
  const totpSecret = randomSecret();
  const backupCodes = generateBackupCodes();
  const account: StoredAccount = {
    name: input.name.trim() || "Yönetici",
    email,
    passwordHash: hash,
    salt,
    totpSecret,
    backupCodeHashes: await hashBackupCodes(backupCodes),
    createdAt: new Date().toISOString(),
    deviceId: currentDeviceId(),
    deviceLabel: deviceLabel(),
    failedAttempts: 0,
  };
  saveAccount(account);
  logAuthEvent("register", `Hesap oluşturuldu: ${email}`);
  return { ok: true, totpSecret, backupCodes };
}

/** Kayıt sonrası kimlik doğrulayıcı kurulumunu onaylar ve oturumu açar. */
export async function confirmTotpSetup(code: string, secret: string): Promise<boolean> {
  if (!(await verifyTotp(secret, code))) return false;
  startSession();
  return true;
}

export type PasswordCheck =
  | { ok: true }
  | { ok: false; error: string; lockedForMs?: number };

export async function checkPassword(email: string, password: string): Promise<PasswordCheck> {
  const account = loadAccount();
  if (!account) return { ok: false, error: "Kayıtlı yönetici hesabı bulunamadı." };
  if (account.lockedUntil && account.lockedUntil > Date.now()) {
    const minutes = Math.ceil((account.lockedUntil - Date.now()) / 60_000);
    return { ok: false, error: `Çok fazla hatalı deneme. ${minutes} dakika sonra tekrar dene.` };
  }
  if (email.trim().toLowerCase() !== account.email) {
    return { ok: false, error: "E-posta veya parola hatalı." };
  }
  const { hash } = await derivePassword(password, account.salt);
  if (hash !== account.passwordHash) {
    const failedAttempts = account.failedAttempts + 1;
    const locked = failedAttempts >= MAX_ATTEMPTS;
    saveAccount({
      ...account,
      failedAttempts: locked ? 0 : failedAttempts,
      lockedUntil: locked ? Date.now() + LOCK_MS : account.lockedUntil,
    });
    logAuthEvent("login-failed", `Hatalı parola: ${account.email}`);
    return {
      ok: false,
      error: locked
        ? "Beş hatalı denemeden sonra giriş 5 dakika kilitlendi."
        : `E-posta veya parola hatalı. Kalan deneme: ${MAX_ATTEMPTS - failedAttempts}.`,
    };
  }
  if (account.deviceId !== currentDeviceId()) {
    return {
      ok: false,
      error: "Bu cihaz yetkili değil. Giriş yalnızca kayıtlı cihazdan yapılabilir.",
    };
  }
  return { ok: true };
}

export async function checkSecondFactor(code: string): Promise<boolean> {
  const account = loadAccount();
  if (!account) return false;
  const normalized = code.trim().toUpperCase();
  if (/^\d{6}$/.test(normalized)) {
    if (await verifyTotp(account.totpSecret, normalized)) return true;
  }
  const hashed = await sha256Hex(normalized);
  const index = account.backupCodeHashes.indexOf(hashed);
  if (index >= 0) {
    const remaining = [...account.backupCodeHashes];
    remaining.splice(index, 1);
    saveAccount({ ...account, backupCodeHashes: remaining });
    return true;
  }
  return false;
}

export function startSession(): AdminSession | null {
  const account = loadAccount();
  if (!account) return null;
  const now = Date.now();
  const session: AdminSession = {
    token: randomToken(),
    email: account.email,
    deviceId: currentDeviceId(),
    startedAt: now,
    expiresAt: now + SESSION_TTL_MS,
  };
  writeJson(sessionStore(), SESSION_KEY, session);
  saveAccount({ ...account, lastLoginAt: new Date(now).toISOString(), failedAttempts: 0, lockedUntil: undefined });
  logAuthEvent("login", `Oturum açıldı: ${account.email}`);
  return session;
}

export function getSession(): AdminSession | null {
  const session = readJson<AdminSession>(sessionStore(), SESSION_KEY);
  if (!session) return null;
  if (session.expiresAt <= Date.now() || session.deviceId !== currentDeviceId()) {
    endSession();
    return null;
  }
  return session;
}

/** Kullanıcı etkileşiminde oturum süresini uzatır. */
export function touchSession(): void {
  const session = readJson<AdminSession>(sessionStore(), SESSION_KEY);
  if (!session) return;
  const now = Date.now();
  if (session.expiresAt <= now) {
    endSession();
    return;
  }
  writeJson(sessionStore(), SESSION_KEY, { ...session, expiresAt: now + SESSION_TTL_MS });
}

export function endSession(): void {
  try {
    sessionStore()?.removeItem(SESSION_KEY);
  } catch {
    // yoksay
  }
}

export function logout(): void {
  const account = loadAccount();
  endSession();
  if (account) logAuthEvent("logout", `Oturum kapatıldı: ${account.email}`);
}

/** Cihaz kaybı: yalnızca kayıt anahtarıyla bu tarayıcı yeniden yetkilendirilir. */
export async function reauthorizeDevice(key: string): Promise<boolean> {
  const account = loadAccount();
  if (!account) return false;
  if (!(await registerKeyValid(key))) return false;
  saveAccount({
    ...account,
    deviceId: currentDeviceId(),
    deviceLabel: deviceLabel(),
    failedAttempts: 0,
    lockedUntil: undefined,
  });
  logAuthEvent("device-reset", `Cihaz yeniden yetkilendirildi: ${account.email}`);
  return true;
}
