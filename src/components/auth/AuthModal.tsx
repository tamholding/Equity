"use client";
import { Modal } from "@/components/ui/kit";
import { useI18n } from "@/components/ui/i18n";
import { LoginForm } from "./LoginForm";

export function AuthModal({ open, onClose, registrationOpen }: { open: boolean; onClose: () => void; registrationOpen: boolean }) {
  const { t } = useI18n();
  return (
    <Modal open={open} onClose={onClose} title={t("auth.loginTitle")} labelClose={t("common.close")}>
      <p className="-mt-1 mb-5 text-sm text-muted">{t("auth.loginSub")}</p>
      <LoginForm registrationOpen={registrationOpen} onSwitchToRegister={() => window.location.assign("/register")} />
    </Modal>
  );
}
