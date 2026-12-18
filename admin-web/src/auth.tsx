import { createContext, useContext, useEffect, useMemo, useState } from "react";
import { Navigate, Outlet, useLocation } from "react-router-dom";
import { api, clearTokens, errorMessage, getAccess, isApiError, setOnUnauthorized, setTokens, type UserPublic } from "./api";

type Challenge = {
  challenge_id: string;
  masked_phone: string;
  purpose: string;
  email: string;
};

type AuthState = {
  user: UserPublic | null;
  loading: boolean;
  challenge: Challenge | null;
  login: (email: string, phone: string) => Promise<void>;
  verify: (code: string) => Promise<void>;
  resend: () => Promise<void>;
  logout: () => Promise<void>;
  setChallenge: (value: Challenge | null) => void;
};

const AuthContext = createContext<AuthState | null>(null);

export function AuthProvider({ children }: { children: React.ReactNode }) {
  const [user, setUser] = useState<UserPublic | null>(null);
  const [loading, setLoading] = useState(true);
  const [challenge, setChallenge] = useState<Challenge | null>(null);

  useEffect(() => {
    setOnUnauthorized(() => {
      setUser(null);
      setChallenge(null);
    });
    return () => setOnUnauthorized(null);
  }, []);

  useEffect(() => {
    let cancelled = false;
    async function boot() {
      if (!getAccess()) {
        setLoading(false);
        return;
      }
      try {
        const me = await api<UserPublic>("/admin/session");
        if (!cancelled) setUser(me);
      } catch (error) {
        clearTokens();
        if (!cancelled) setUser(null);
        void error;
      } finally {
        if (!cancelled) setLoading(false);
      }
    }
    void boot();
    return () => {
      cancelled = true;
    };
  }, []);

  const value = useMemo<AuthState>(
    () => ({
      user,
      loading,
      challenge,
      setChallenge,
      async login(email, phone) {
        const body = await api<{ challenge_id: string; masked_phone: string; purpose: string }>(
          "/auth/admin-login",
          { method: "POST", body: JSON.stringify({ email, country_code: "+968", phone, device_name: "Cyber Sense CP" }) },
          false,
        );
        setChallenge({ challenge_id: body.challenge_id, masked_phone: body.masked_phone, purpose: body.purpose, email });
      },
      async verify(code) {
        if (!challenge) throw new Error("No login challenge");
        const body = await api<{ access_token?: string; refresh_token?: string; user?: UserPublic }>(
          "/auth/verify-otp",
          {
            method: "POST",
            body: JSON.stringify({ challenge_id: challenge.challenge_id, code, device_name: "Cyber Sense CP" }),
          },
          false,
        );
        setTokens(body.access_token, body.refresh_token);
        if (body.user?.role === "admin") {
          setUser(body.user);
          setChallenge(null);
          try {
            const me = await api<UserPublic>("/admin/session");
            setUser(me);
          } catch {
            /* verify already returned an admin user */
          }
          return;
        }
        try {
          const me = await api<UserPublic>("/admin/session");
          setUser(me);
          setChallenge(null);
        } catch (error) {
          try {
            await api("/auth/logout", { method: "DELETE" });
          } catch {
            /* ignore */
          }
          clearTokens();
          setUser(null);
          if (isApiError(error) && error.status === 403) {
            const denied = { status: 403, code: "FORBIDDEN", message: "This account is not an administrator." };
            throw denied;
          }
          throw error;
        }
      },
      async resend() {
        if (!challenge) throw new Error("No login challenge");
        const body = await api<{ challenge_id: string; masked_phone: string; purpose: string }>(
          "/auth/resend-otp",
          { method: "POST", body: JSON.stringify({ challenge_id: challenge.challenge_id }) },
          false,
        );
        setChallenge({ ...challenge, challenge_id: body.challenge_id, masked_phone: body.masked_phone, purpose: body.purpose });
      },
      async logout() {
        try {
          await api("/auth/logout", { method: "DELETE" });
        } catch {
          /* still clear locally */
        }
        clearTokens();
        setUser(null);
        setChallenge(null);
      },
    }),
    [user, loading, challenge],
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth(): AuthState {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error("AuthProvider missing");
  return ctx;
}

export function RequireAdmin() {
  const { user, loading } = useAuth();
  const location = useLocation();
  if (loading) return <div className="boot">Loading control panel…</div>;
  if (!user) return <Navigate to="/login" replace state={{ from: location.pathname }} />;
  return <Outlet />;
}
