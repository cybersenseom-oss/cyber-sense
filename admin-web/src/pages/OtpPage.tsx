import { FormEvent, useState } from "react";
import { Navigate, useNavigate } from "react-router-dom";
import { useAuth } from "../auth";
import { errorMessage } from "../api";

export function OtpPage() {
  const { challenge, verify, resend, user } = useAuth();
  const navigate = useNavigate();
  const [code, setCode] = useState("");
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);

  if (user) return <Navigate to="/" replace />;
  if (!challenge) return <Navigate to="/login" replace />;

  async function onSubmit(event: FormEvent) {
    event.preventDefault();
    setError("");
    setBusy(true);
    try {
      await verify(code.trim());
      navigate("/");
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
            <p>WhatsApp verification</p>
          </div>
        </div>
        <h2>Enter the 6-digit code</h2>
        <p className="lede">
          Sent to {challenge.masked_phone}. The code expires in 60 seconds. It is never shown here.
        </p>
        {error ? <div className="alert">{error}</div> : null}
        <label className="field">
          <span>OTP</span>
          <input inputMode="numeric" pattern="\d{6}" maxLength={6} required value={code} onChange={(e) => setCode(e.target.value.replace(/\D/g, "").slice(0, 6))} />
        </label>
        <button className="btn btn-primary" disabled={busy || code.length !== 6}>
          {busy ? "Verifying…" : "Verify and enter"}
        </button>
        <button
          type="button"
          className="btn btn-ghost"
          style={{ width: "100%", marginTop: 8 }}
          onClick={() => {
            void resend().catch((err) => setError(errorMessage(err)));
          }}
        >
          Resend code
        </button>
      </form>
    </div>
  );
}
