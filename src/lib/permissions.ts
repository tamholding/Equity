// Permission catalogue and default role grants. Roles stay customisable from the
// admin panel (roles.manage); SUPER_ADMIN always keeps every permission.

export const PERMISSIONS = {
  dashboard: ["dashboard.view"],
  clients: [
    "clients.view", "clients.create", "clients.update", "clients.status",
    "clients.notify", "clients.reset_password", "accounts.create",
  ],
  finance: [
    "transactions.view", "transactions.create", "transactions.approve", "transactions.reverse",
    "documents.view", "statements.export",
  ],
  requests: ["requests.view", "requests.review", "requests.complete"],
  content: ["cms.view", "cms.edit", "cms.publish", "messages.view", "messages.manage"],
  administration: ["staff.view", "staff.manage", "roles.manage", "audit.view", "security.view", "settings.manage"],
} as const;

export const ALL_PERMISSIONS: string[] = Object.values(PERMISSIONS).flat();

export const PERMISSION_GROUP: Record<string, string> = Object.fromEntries(
  Object.entries(PERMISSIONS).flatMap(([g, ps]) => ps.map((p) => [p, g])),
);

export const ROLES: Record<string, { nameEn: string; nameAr: string; isStaff: boolean; grants: string[] }> = {
  SUPER_ADMIN: { nameEn: "Super Admin", nameAr: "المدير العام", isStaff: true, grants: ALL_PERMISSIONS },
  ADMIN: {
    nameEn: "Admin", nameAr: "مدير", isStaff: true,
    grants: ALL_PERMISSIONS.filter((p) => p !== "roles.manage"),
  },
  FINANCE_MANAGER: {
    nameEn: "Finance Manager", nameAr: "مدير مالي", isStaff: true,
    grants: [
      "dashboard.view", "clients.view", "clients.notify", ...PERMISSIONS.finance, ...PERMISSIONS.requests,
    ],
  },
  SUPPORT_AGENT: {
    nameEn: "Support Agent", nameAr: "موظف دعم", isStaff: true,
    grants: [
      "dashboard.view", "clients.view", "clients.notify", "clients.reset_password",
      "requests.view", "messages.view", "messages.manage",
    ],
  },
  CONTENT_MANAGER: {
    nameEn: "Content Manager", nameAr: "مدير المحتوى", isStaff: true,
    grants: ["cms.view", "cms.edit", "cms.publish", "messages.view"],
  },
  CLIENT: { nameEn: "Client", nameAr: "عميل", isStaff: false, grants: [] },
};
