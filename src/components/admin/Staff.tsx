"use client";
import { useEffect, useState } from "react";
import { ShieldCheck, ShieldOff, UserPlus } from "lucide-react";
import { api } from "@/components/ui/api";
import { useI18n } from "@/components/ui/i18n";
import { Modal, StatusChip } from "@/components/ui/kit";
import { pick } from "@/lib/i18n";
import { ACCOUNT_STATUS_LABELS, lbl } from "@/lib/labels";
import { Loading, PageHead, useAction, useLoad, usePerm } from "./AdminKit";

type S = { id: string; fullName: string; email: string; status: string; isDemo: boolean; totpEnabledAt: string | null; createdAt: string; role: { key: string; nameAr: string; nameEn: string } };
type Role = { key: string; nameAr: string; nameEn: string; users: number; permissions: string[] };

export function Staff() {
  const { t, locale, date } = useI18n();
  const can = usePerm();
  const { data, reload } = useLoad<{ items: S[]; roles: { key: string; nameAr: string; nameEn: string }[] }>("/api/v1/admin/staff");
  const { data: rdata, reload: reloadRoles } = useLoad<{ groups: Record<string, string[]>; roles: Role[] }>("/api/v1/admin/roles");
  const { busy, run } = useAction();
  const [create, setCreate] = useState(false);
  const act = (id: string, body: object) => run(async (code) => { await api(`/api/v1/admin/staff/${id}`, { body: { ...body, stepUpCode: code } }); reload(); reloadRoles(); });
  if (!data) return <Loading />;
  return (
    <div className="space-y-8">
      <div>
        <PageHead title={t("adm.staff")}>{can("staff.manage") && <button type="button" className="btn-primary btn-sm" onClick={() => setCreate(true)}><UserPlus size={16} />{t("adm.newStaff")}</button>}</PageHead>
        <div className="overflow-x-auto rounded-[var(--radius)] border border-black/8 bg-white">
          <table className="table-x">
            <thead><tr><th>{t("adm.staffMember")}</th><th>{t("adm.role")}</th><th>2FA</th><th>{t("common.status")}</th><th>{t("dash.opened")}</th>{can("staff.manage") && <th />}</tr></thead>
            <tbody>{data.items.map((s) => (
              <tr key={s.id}>
                <td><span className="font-bold">{s.fullName}</span>{s.isDemo && <span className="chip ms-2 bg-amber-100 text-amber-800">{t("demo.badge")}</span>}<span className="block text-xs text-muted">{s.email}</span></td>
                <td>{can("staff.manage") ? (
                  <select value={s.role.key} disabled={busy} className="input w-auto py-1.5 text-xs" aria-label={t("adm.role")} onChange={(e) => act(s.id, { action: "role", roleKey: e.target.value })}>
                    {data.roles.map((r) => <option key={r.key} value={r.key}>{pick(r, "name", locale)}</option>)}
                  </select>) : pick(s.role, "name", locale)}</td>
                <td>{s.totpEnabledAt ? <ShieldCheck size={18} className="text-profit" /> : <ShieldOff size={18} className="text-amber-600" />}</td>
                <td><StatusChip status={s.status} label={lbl(ACCOUNT_STATUS_LABELS, s.status, locale)} /></td>
                <td className="text-xs">{date(s.createdAt, false)}</td>
                {can("staff.manage") && <td className="space-x-1 whitespace-nowrap rtl:space-x-reverse">
                  <button type="button" disabled={busy} className="btn-outline btn-sm text-ink" onClick={() => act(s.id, { action: s.status === "ACTIVE" ? "suspend" : "activate" })}>{s.status === "ACTIVE" ? t("adm.suspend") : t("adm.activate")}</button>
                  <button type="button" disabled={busy} className="btn-outline btn-sm text-ink" onClick={() => act(s.id, { action: "reset_2fa" })}>2FA ↺</button>
                  <button type="button" disabled={busy} className="btn-outline btn-sm text-ink" onClick={() => act(s.id, { action: "reset_password" })}>{t("adm.sendReset")}</button>
                </td>}
              </tr>
            ))}</tbody>
          </table>
        </div>
      </div>
      {rdata && <RoleMatrix groups={rdata.groups} roles={rdata.roles} editable={can("roles.manage")} onSaved={reloadRoles} />}
      <Modal open={create} onClose={() => setCreate(false)} title={t("adm.newStaff")} labelClose={t("common.close")}>
        <form className="space-y-3" onSubmit={(e) => {
          e.preventDefault();
          const f = Object.fromEntries(new FormData(e.currentTarget)) as Record<string, string>;
          run(async () => { await api("/api/v1/admin/staff", { body: f }); setCreate(false); reload(); });
        }}>
          <label className="block"><span className="label">{t("common.name")}</span><input name="fullName" required minLength={2} className="input" /></label>
          <label className="block"><span className="label">{t("common.email")}</span><input name="email" type="email" required className="input" dir="ltr" /></label>
          <label className="block"><span className="label">{t("adm.role")}</span><select name="roleKey" className="input">{data.roles.map((r) => <option key={r.key} value={r.key}>{pick(r, "name", locale)}</option>)}</select></label>
          <p className="text-xs text-muted">{t("auth.setup2faSub")}</p>
          <button disabled={busy} className="btn-primary w-full">{t("common.save")}</button>
        </form>
      </Modal>
    </div>
  );
}

function RoleMatrix({ groups, roles, editable, onSaved }: { groups: Record<string, string[]>; roles: Role[]; editable: boolean; onSaved: () => void }) {
  const { t, locale } = useI18n();
  const { busy, run } = useAction();
  const [state, setState] = useState<Record<string, Set<string>>>({});
  useEffect(() => setState(Object.fromEntries(roles.map((r) => [r.key, new Set(r.permissions)]))), [roles]);
  const locked = (k: string) => k === "SUPER_ADMIN" || !editable;
  const toggle = (role: string, p: string) => setState((s) => {
    const n = new Set(s[role]);
    if (n.has(p)) n.delete(p); else n.add(p);
    return { ...s, [role]: n };
  });
  return (
    <section>
      <PageHead title={t("adm.permissions")} />
      <div className="overflow-x-auto rounded-[var(--radius)] border border-black/8 bg-white">
        <table className="table-x">
          <thead><tr><th>{t("adm.permissions")}</th>{roles.map((r) => <th key={r.key} className="text-center">{pick(r, "name", locale)}<span className="block font-normal normal-case">({r.users})</span></th>)}</tr></thead>
          <tbody>
            {Object.entries(groups).flatMap(([g, ps]) => [
              <tr key={g}><td colSpan={roles.length + 1} className="bg-surface text-xs font-extrabold uppercase text-brand-deep">{g}</td></tr>,
              ...ps.map((p) => (
                <tr key={p}><td className="font-mono text-xs">{p}</td>
                  {roles.map((r) => <td key={r.key} className="text-center"><input type="checkbox" className="size-4 accent-[var(--c-primary-deep)]" checked={state[r.key]?.has(p) ?? false} disabled={locked(r.key)} onChange={() => toggle(r.key, p)} aria-label={`${r.key} ${p}`} /></td>)}
                </tr>
              )),
            ])}
          </tbody>
          {editable && (
            <tfoot><tr><td />{roles.map((r) => <td key={r.key} className="text-center">{!locked(r.key) && (
              <button type="button" disabled={busy} className="btn-dark btn-sm" onClick={() => run(async (code) => { await api(`/api/v1/admin/roles/${r.key}`, { method: "PUT", body: { permissions: [...(state[r.key] ?? [])], stepUpCode: code } }); onSaved(); })}>{t("common.save")}</button>
            )}</td>)}</tr></tfoot>
          )}
        </table>
      </div>
    </section>
  );
}
