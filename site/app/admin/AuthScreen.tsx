"use client";

import { useEffect, useMemo, useState } from "react";
import { useRouter } from "next/navigation";
import Link from "next/link";
import { ArrowRight, Check, Copy, KeyRound, Lock, ShieldCheck, Smartphone } from "lucide-react";
import {
  accountExists,
  checkPassword,
  checkSecondFactor,
  confirmTotpSetup,
  createAccount,
  currentDeviceId,
  deviceLabel,
  endSession,
  getSession,
  reauthorizeDevice,
  startSession,
} from "./auth";
import { otpauthUrl } from "../../lib/totp";

type Mode = "login" | "register";
type Step = "credentials" | "totp-setup" | "totp-verify" | "backup" | "second-factor" | "device";

function Brand() {
  return (
    <div className="mb-6 flex items-center gap-2.5">
      <span className="grid h-9 w-9 place-items-center rounded-[10px] bg-paper">
        <img src="/brand/logo.png" alt="" width={24} height={22} className="h-[22px] w-[24px] object-contain" />
      </span>
      <div className="leading-tight">
        <b className="block font-display text-[15px] font-bold tracking-[-0.02em] text-paper">websachat</b>
        <span className="font-mono text-[9px] tracking-[0.16em] text-mist uppercase">Yönetim paneli</span>
      </div>
    </div>
  );
}

const inputCx =
  "w-full min-w-0 rounded-xl border border-white/12 bg-white/[0.03] px-3 py-2.5 text-[16px] sm:text-[13px] text-paper outline-none placeholder:text-mist/40 focus:border-cyan/40";
const labelCx = "grid min-w-0 gap-1.5";
const labelTextCx = "font-mono text-[9.5px] tracking-[0.12em] text-mist uppercase";
const primaryCx =
  "w-full rounded-xl bg-paper px-4 py-2.5 text-[12.5px] font-bold text-ink transition-opacity disabled:opacity-40";

function Field({
  label,
  ...props
}: { label: string } & React.InputHTMLAttributes<HTMLInputElement>) {
  const id = useMemo(() => `f-${label.toLowerCase().replace(/[^a-z0-9]+/g, "-")}`, [label]);
  return (
    <label className={labelCx} htmlFor={id}>
      <span className={labelTextCx}>{label}</span>
      <input id={id} {...props} className={inputCx} />
    </label>
  );
}

export default function AuthScreen({ mode }: { mode: Mode }) {
  const router = useRouter();
  const [step, setStep] = useState<Step>(mode === "login" ? "credentials" : "credentials");
  const [existing, setExisting] = useState(false);
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);

  const [name, setName] = useState("");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [registerKey, setRegisterKey] = useState("");
  const [code, setCode] = useState("");
  const [secret, setSecret] = useState("");
  const [backupCodes, setBackupCodes] = useState<string[]>([]);
  const [savedCodes, setSavedCodes] = useState(false);
  const [copied, setCopied] = useState("");
  const [deviceKey, setDeviceKey] = useState("");

  useEffect(() => {
    setExisting(accountExists());
    if (getSession()) router.replace("/admin/");
  }, [router]);

  const device = useMemo(() => (typeof window === "undefined" ? "" : deviceLabel()), []);

  const copy = async (value: string, tag: string) => {
    try {
      await navigator.clipboard.writeText(value);
      setCopied(tag);
      window.setTimeout(() => setCopied(""), 1800);
    } catch {
      setCopied("");
    }
  };

  const submitLogin = async (event: React.FormEvent) => {
    event.preventDefault();
    setBusy(true);
    setError("");
    const result = await checkPassword(email, password);
    setBusy(false);
    if (!result.ok) {
      setError(result.error);
      if (result.error.startsWith("Bu cihaz")) setStep("device");
      return;
    }
    setStep("second-factor");
    setPassword("");
  };

  const submitSecondFactor = async (event: React.FormEvent) => {
    event.preventDefault();
    setBusy(true);
    const ok = await checkSecondFactor(code);
    setBusy(false);
    if (!ok) {
      setError("Kod geçersiz. Doğrulayıcı uygulamadaki güncel kodu veya yedek kodu kullan.");
      return;
    }
    startSession();
    router.replace("/admin/");
  };

  const submitRegister = async (event: React.FormEvent) => {
    event.preventDefault();
    setBusy(true);
    setError("");
    const result = await createAccount({ name, email, password, registerKey });
    setBusy(false);
    if (!result.ok) {
      setError(result.error);
      return;
    }
    setSecret(result.totpSecret);
    setBackupCodes(result.backupCodes);
    setPassword("");
    setRegisterKey("");
    setStep("totp-setup");
  };

  const submitTotpSetup = async (event: React.FormEvent) => {
    event.preventDefault();
    setBusy(true);
    const ok = await confirmTotpSetup(code, secret);
    setBusy(false);
    if (!ok) {
      setError("Kod doğrulanamadı. Doğrulayıcı uygulamadaki 6 haneli kodu gir.");
      return;
    }
    setCode("");
    setStep("backup");
  };

  const submitDevice = async (event: React.FormEvent) => {
    event.preventDefault();
    setBusy(true);
    const ok = await reauthorizeDevice(deviceKey);
    setBusy(false);
    if (!ok) {
      setError("Kayıt anahtarı geçersiz.");
      return;
    }
    setError("");
    setDeviceKey("");
    setStep("second-factor");
  };

  const downloadBackup = () => {
    const body = [
      "Websachat yönetim paneli yedek kodları",
      `Hesap: ${email}`,
      `Oluşturma: ${new Date().toLocaleString("tr-TR")}`,
      "",
      ...backupCodes,
      "",
      "Her kod yalnızca bir kez kullanılabilir. Güvenli bir yerde sakla.",
    ].join("\n");
    const url = URL.createObjectURL(new Blob([body], { type: "text/plain;charset=utf-8" }));
    const link = document.createElement("a");
    link.href = url;
    link.download = "websachat-yedek-kodlar.txt";
    link.click();
    URL.revokeObjectURL(url);
  };

  return (
    <div className="grid min-h-dvh w-full place-items-center overflow-x-hidden bg-[#050c15] px-3 py-8 sm:px-4 sm:py-10">
      <div className="w-full min-w-0 max-w-[440px]">
        <Brand />

        <div className="min-w-0 rounded-2xl border border-white/10 bg-[#0a1524]/90 p-4 sm:p-6">
          <span className="inline-flex max-w-full items-center gap-1.5 rounded-full border border-cyan/25 bg-cyan/10 px-2.5 py-1 font-mono text-[9.5px] tracking-[0.12em] text-cyan uppercase">
            <ShieldCheck size={11} />
            {step === "totp-setup" || step === "backup" ? "iki adımlı doğrulama kurulumu" : "iki adımlı doğrulama zorunlu"}
          </span>

          {step === "credentials" && mode === "login" && (
            <form onSubmit={submitLogin} className="mt-4 grid min-w-0 gap-3.5">
              <h1 className="font-display text-[22px] leading-tight font-semibold tracking-[-0.02em] text-paper">
                Yönetici girişi
              </h1>
              <p className="text-[12.5px] leading-relaxed text-mist">
                Yalnızca kayıtlı cihaz ve doğrulayıcı uygulama ile giriş yapılabilir.
              </p>
              <Field label="E-posta" type="email" value={email} onChange={(e) => setEmail(e.target.value)} autoComplete="username" required />
              <Field label="Parola" type="password" value={password} onChange={(e) => setPassword(e.target.value)} autoComplete="current-password" required />
              {error && <p role="alert" className="text-[11.5px] break-words text-[#ff9a9a]">{error}</p>}
              <button type="submit" disabled={busy || !email || !password} className={primaryCx}>
                Devam et
              </button>
              {!existing && (
                <p className="text-[11.5px] text-mist">
                  Henüz hesap yok.{" "}
                  <Link href="/admin/kayit" className="font-semibold text-cyan">Yönetici kaydı oluştur</Link>
                </p>
              )}
              <button
                type="button"
                onClick={() => { setStep("device"); setError(""); }}
                className="text-left text-[11px] text-mist underline decoration-white/20"
              >
                Bu cihaz yetkili değil mi?
              </button>
            </form>
          )}

          {step === "second-factor" && (
            <form onSubmit={submitSecondFactor} className="mt-4 grid min-w-0 gap-3.5">
              <h1 className="font-display text-[22px] leading-tight font-semibold tracking-[-0.02em] text-paper">
                Doğrulama kodunu gir
              </h1>
              <p className="text-[12.5px] leading-relaxed text-mist">
                Doğrulayıcı uygulamandaki 6 haneli kodu gir. Kodu kaybettiysen yedek kodlarından birini kullanabilirsin.
              </p>
              <Field
                label="6 haneli kod veya yedek kod"
                value={code}
                onChange={(e) => { setCode(e.target.value.toUpperCase().slice(0, 9)); setError(""); }}
                inputMode="numeric"
                autoComplete="one-time-code"
                autoFocus
                placeholder="000000"
              />
              {error && <p role="alert" className="text-[11.5px] break-words text-[#ff9a9a]">{error}</p>}
              <button type="submit" disabled={busy || code.length < 6} className={primaryCx}>
                Doğrula ve panele gir
              </button>
              <p className="flex items-center gap-1.5 text-[11px] text-mist">
                <Smartphone size={11} /> {device}
              </p>
            </form>
          )}

          {step === "credentials" && mode === "register" && (
            <form onSubmit={submitRegister} className="mt-4 grid min-w-0 gap-3.5">
              <h1 className="font-display text-[22px] leading-tight font-semibold tracking-[-0.02em] text-paper">
                Yönetici kaydı
              </h1>
              <p className="text-[12.5px] leading-relaxed text-mist">
                Kayıt için yönetici kayıt anahtarı gerekir. Hesap oluşturulduğunda bu cihaz yetkilendirilir;
                başka cihazdan giriş yapılamaz.
              </p>
              {existing && (
                <p className="rounded-xl border border-[#ffb86b]/25 bg-[#ffb86b]/10 px-3 py-2 text-[11.5px] text-[#ffcf9a]">
                  Bu tarayıcıda zaten bir yönetici hesabı var.{" "}
                  <Link href="/admin/giris" className="font-semibold underline">Giriş yap</Link>.
                </p>
              )}
              <Field label="Ad soyad" value={name} onChange={(e) => setName(e.target.value)} autoComplete="name" required />
              <Field label="E-posta" type="email" value={email} onChange={(e) => setEmail(e.target.value)} autoComplete="email" required />
              <Field
                label="Parola"
                type="password"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                autoComplete="new-password"
                placeholder="En az 10 karakter, büyük/küçük harf ve rakam"
                required
              />
              <Field
                label="Yönetici kayıt anahtarı"
                type="password"
                value={registerKey}
                onChange={(e) => setRegisterKey(e.target.value)}
                autoComplete="off"
                required
              />
              {error && <p role="alert" className="text-[11.5px] break-words text-[#ff9a9a]">{error}</p>}
              <button type="submit" disabled={busy || existing} className={primaryCx}>
                Hesabı oluştur
              </button>
              <p className="text-[11.5px] text-mist">
                Hesabın var mı?{" "}
                <Link href="/admin/giris" className="font-semibold text-cyan">Giriş yap</Link>
              </p>
            </form>
          )}

          {step === "totp-setup" && (
            <div className="mt-4 grid min-w-0 gap-3.5">
              <h1 className="font-display text-[22px] leading-tight font-semibold tracking-[-0.02em] text-paper">
                Doğrulayıcı uygulamayı bağla
              </h1>
              <p className="text-[12.5px] leading-relaxed text-mist">
                Authenticator, Google Authenticator veya 1Password ile bu anahtarı ekle. Kurulumdan sonra
                uygulamanın ürettiği kodu gir.
              </p>
              <div className="rounded-xl border border-white/12 bg-white/[0.03] p-3">
                <span className={labelTextCx}>Gizli anahtar</span>
                <div className="mt-1.5 flex flex-wrap items-center gap-2">
                  <code className="min-w-0 flex-1 font-mono text-[12px] leading-relaxed tracking-[0.08em] break-all text-paper select-all">
                    {secret}
                  </code>
                  <button
                    type="button"
                    onClick={() => copy(secret, "secret")}
                    className="inline-flex shrink-0 items-center gap-1 rounded-lg border border-white/12 px-2 py-1 text-[10.5px] text-mist"
                  >
                    {copied === "secret" ? <Check size={11} /> : <Copy size={11} />}
                    {copied === "secret" ? "Kopyalandı" : "Kopyala"}
                  </button>
                </div>
                <a
                  href={otpauthUrl(secret, email || "yonetici")}
                  className="mt-2 inline-block text-[11px] font-semibold text-cyan"
                >
                  otpauth bağlantısını aç
                </a>
              </div>
              <form onSubmit={submitTotpSetup} className="grid min-w-0 gap-3.5">
                <Field
                  label="Uygulamadaki 6 haneli kod"
                  value={code}
                  onChange={(e) => { setCode(e.target.value.replace(/\D/g, "").slice(0, 6)); setError(""); }}
                  inputMode="numeric"
                  autoComplete="one-time-code"
                  placeholder="000000"
                  required
                />
                {error && <p role="alert" className="text-[11.5px] break-words text-[#ff9a9a]">{error}</p>}
                <button type="submit" disabled={busy || code.length !== 6} className={primaryCx}>
                  Kurulumu doğrula
                </button>
              </form>
            </div>
          )}

          {step === "backup" && (
            <div className="mt-4 grid min-w-0 gap-3.5">
              <h1 className="font-display text-[22px] leading-tight font-semibold tracking-[-0.02em] text-paper">
                Yedek kodlarını sakla
              </h1>
              <p className="text-[12.5px] leading-relaxed text-mist">
                Telefonunu kaybedersen bu kodlardan biriyle giriş yapabilirsin. Her kod yalnızca bir kez geçerlidir.
              </p>
              <ul className="grid grid-cols-2 gap-x-3 gap-y-1.5 rounded-xl border border-white/12 bg-white/[0.03] p-3 font-mono text-[12px] tracking-[0.04em] text-paper select-all sm:text-[12.5px] sm:tracking-[0.08em]">
                {backupCodes.map((item) => (
                  <li key={item}>{item}</li>
                ))}
              </ul>
              <div className="flex flex-wrap gap-2">
                <button
                  type="button"
                  onClick={() => copy(backupCodes.join("\n"), "codes")}
                  className="inline-flex min-w-[8rem] flex-1 items-center justify-center gap-1.5 rounded-xl border border-white/12 px-3 py-2 text-[11.5px] text-paper"
                >
                  {copied === "codes" ? <Check size={12} /> : <Copy size={12} />}
                  {copied === "codes" ? "Kopyalandı" : "Kopyala"}
                </button>
                <button
                  type="button"
                  onClick={downloadBackup}
                  className="inline-flex min-w-[8rem] flex-1 items-center justify-center gap-1.5 rounded-xl border border-white/12 px-3 py-2 text-[11.5px] text-paper"
                >
                  <ArrowRight size={12} className="rotate-90" /> İndir
                </button>
              </div>
              <button
                type="button"
                onClick={() => window.print()}
                className="inline-flex items-center justify-center rounded-xl border border-white/12 px-3 py-2 text-[11.5px] text-paper"
              >
                Yazdır
              </button>
              <label className="flex items-start gap-2 text-[12px] leading-snug text-mist">
                <input
                  type="checkbox"
                  checked={savedCodes}
                  onChange={(e) => setSavedCodes(e.target.checked)}
                  className="mt-0.5 h-4 w-4 shrink-0"
                />
                <span>Yedek kodları güvenli bir yere kaydettim.</span>
              </label>
              <button
                type="button"
                disabled={!savedCodes}
                onClick={() => router.replace("/admin/")}
                className={primaryCx}
              >
                Panele gir
              </button>
            </div>
          )}

          {step === "device" && (
            <form onSubmit={submitDevice} className="mt-4 grid min-w-0 gap-3.5">
              <h1 className="font-display text-[22px] leading-tight font-semibold tracking-[-0.02em] text-paper">
                Cihazı yetkilendir
              </h1>
              <p className="text-[12.5px] leading-relaxed text-mist">
                Giriş yalnızca kayıtlı cihazdan yapılabilir. Yeni bir cihazdan giriş için yönetici kayıt anahtarını gir;
                bu tarayıcı yetkili cihaz olarak kaydedilir.
              </p>
              <p className="flex items-center gap-1.5 font-mono text-[10px] tracking-[0.1em] text-mist uppercase">
                <KeyRound size={11} /> cihaz: {device} · {currentDeviceId().slice(0, 8)}
              </p>
              <Field
                label="Yönetici kayıt anahtarı"
                type="password"
                value={deviceKey}
                onChange={(e) => { setDeviceKey(e.target.value); setError(""); }}
                autoComplete="off"
                required
              />
              {error && <p role="alert" className="text-[11.5px] break-words text-[#ff9a9a]">{error}</p>}
              <button type="submit" disabled={busy || !deviceKey} className={primaryCx}>
                Bu cihazı yetkilendir
              </button>
              <button
                type="button"
                onClick={() => { setStep("credentials"); setError(""); }}
                className="text-left text-[11px] text-mist underline decoration-white/20"
              >
                Girişe dön
              </button>
            </form>
          )}
        </div>

        <p className="mt-4 text-center text-[11px] leading-relaxed text-mist/80">
          <Lock size={10} className="mr-1 inline" />
          Oturum 30 dakika işlem yapılmazsa kapanır. Giriş denemeleri kaydedilir.
        </p>
        <p className="mt-2 text-center text-[10.5px] text-mist/60">
          <button type="button" onClick={() => { endSession(); }} className="underline decoration-white/15">
            oturumu sıfırla
          </button>
        </p>
      </div>
    </div>
  );
}
