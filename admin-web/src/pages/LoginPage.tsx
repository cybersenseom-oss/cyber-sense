import { FormEvent, useState } from "react";
import { Navigate, useNavigate } from "react-router-dom";
import { useAuth } from "../auth";
import { errorMessage } from "../api";

function nationalNumber(value: string): string {
  const digits = value.replace(/\D/g, "");
  const local = digits.startsWith("968") && digits.length > 8 ? digits.slice(3) : digits;
  return local.slice(0, 8);
}

export function LoginPage() {
  const { user, loading, login } = useAuth();
  const navigate = useNavigate();
  const [email, setEmail] = useState("");
  const [phone, setPhone] = useState("");
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);

  if (!loading && user) return <Navigate to="/" replace />;

  async function onSubmit(event: FormEvent) {
    event.preventDefault();
    setError("");
    setBusy(true);
    try {
      await login(email.trim().toLowerCase(), phone.replace(/\D/g, ""));
      navigate("/otp");
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="auth-shell">
      <form className="auth-card" onSubmit={(event) => void onSubmit(event)}>
        <div className="brand-row">
          <img src="/logo.png" alt="Cyber Sense" />
          <div>
            <h1>CYBER SENSE</h1>
            <p>Administrator control panel</p>
          </div>
        </div>
        <h2>Sign in</h2>
        <p className="lede">Enter the administrator email and WhatsApp number. A code is sent to that number.</p>
        {error ? <div className="alert">{error}</div> : null}
        <label className="field">
          <span>Email</span>
          <input type="email" autoComplete="username" required value={email} onChange={(e) => setEmail(e.target.value)} />
        </label>
        <label className="field">
          <span>WhatsApp number</span>
          <div className="phone-row">
            <span className="dial">+968</span>
            <input
              type="tel"
              inputMode="numeric"
              autoComplete="tel"
              placeholder="79257752"
              required
              value={phone}
              onChange={(e) => setPhone(nationalNumber(e.target.value))}
            />
          </div>
        </label>
        <button className="btn btn-primary" disabled={busy}>
          {busy ? "Checking…" : "Continue"}
        </button>
      </form>
    </div>
  );
}
