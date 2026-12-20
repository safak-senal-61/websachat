"use client";

import { useEffect, useState } from "react";
import type { ReactNode } from "react";
import { useRouter } from "next/navigation";
import { accountExists, getSession, touchSession } from "./auth";

/**
 * Panel kabuğu: geçerli oturum yoksa giriş sayfasına yönlendirir.
 * Oturum 30 dakika işlem yapılmazsa kapanır; her etkileşimde süre yenilenir.
 */
export default function AuthGate({ children }: { children: ReactNode }) {
  const router = useRouter();
  const [state, setState] = useState<"checking" | "allowed">("checking");

  useEffect(() => {
    const session = getSession();
    if (!session) {
      router.replace(accountExists() ? "/admin/giris" : "/admin/kayit");
      return;
    }
    setState("allowed");

    const bump = () => touchSession();
    const expire = window.setInterval(() => {
      if (!getSession()) router.replace("/admin/giris");
    }, 60_000);

    window.addEventListener("click", bump, { passive: true });
    window.addEventListener("keydown", bump);
    window.addEventListener("scroll", bump, { passive: true });
    return () => {
      window.clearInterval(expire);
      window.removeEventListener("click", bump);
      window.removeEventListener("keydown", bump);
      window.removeEventListener("scroll", bump);
    };
  }, [router]);

  if (state === "checking") {
    return (
      <div className="grid min-h-screen place-items-center bg-[#050c15]">
        <span className="font-mono text-[10px] tracking-[0.2em] text-mist uppercase">oturum kontrol ediliyor</span>
      </div>
    );
  }

  return <>{children}</>;
}
