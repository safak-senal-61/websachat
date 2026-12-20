import type { Metadata } from "next";
import AuthScreen from "../AuthScreen";

export const metadata: Metadata = {
  title: "Yönetici Girişi · Websachat",
  description: "Websachat yönetim paneli girişi.",
  robots: { index: false, follow: false, nocache: true },
};

export default function AdminLoginPage() {
  return <AuthScreen mode="login" />;
}
