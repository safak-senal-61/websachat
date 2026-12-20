import type { Metadata } from "next";
import AuthScreen from "../AuthScreen";

export const metadata: Metadata = {
  title: "Yönetici Kaydı · Websachat",
  description: "Websachat yönetim paneli yönetici kaydı.",
  robots: { index: false, follow: false, nocache: true },
};

export default function AdminRegisterPage() {
  return <AuthScreen mode="register" />;
}
