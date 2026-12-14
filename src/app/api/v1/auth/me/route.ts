import { json, route } from "@/lib/http";
import { getAuth } from "@/lib/auth/session";

export const GET = route(async () => {
  const auth = await getAuth();
  if (!auth) return json({ user: null });
  return json({
    user: { ...auth.user, twoFactorPassed: auth.twoFactorPassed },
    permissions: [...auth.permissions],
  });
});
