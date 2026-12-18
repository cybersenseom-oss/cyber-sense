import { FormEvent, useState } from "react";
import { useNavigate } from "react-router-dom";
import { api, errorMessage, type UserPublic } from "../api";

export function AddUserPage() {
  const navigate = useNavigate();
  const [first, setFirst] = useState("");
  const [last, setLast] = useState("");
  const [email, setEmail] = useState("");
  const [country, setCountry] = useState("+968");
  const [phone, setPhone] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);

  async function onSubmit(event: FormEvent) {
    event.preventDefault();
    setBusy(true);
    setError("");
    try {
      const created = await api<UserPublic>("/users", {
        method: "POST",
        body: JSON.stringify({
          full_name: `${first.trim()} ${last.trim()}`.trim(),
          email: email.trim().toLowerCase(),
          country_code: country,
          phone,
          password,
        }),
      });
      navigate(`/users/${created.id}`);
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  return (
    <form className="card" onSubmit={(event) => void onSubmit(event)}>
      <h3 style={{ marginTop: 0 }}>Create a Cyber Sense user</h3>
      <p className="hint">The account is created as a verified user. Administrator role cannot be set from this form.</p>
      {error ? <div className="alert">{error}</div> : null}
      <div className="form-grid">
        <label className="field">
          <span>First name</span>
          <input required minLength={1} value={first} onChange={(e) => setFirst(e.target.value)} />
        </label>
        <label className="field">
          <span>Last name</span>
          <input required minLength={1} value={last} onChange={(e) => setLast(e.target.value)} />
        </label>
        <label className="field span-2">
          <span>Email</span>
          <input type="email" required value={email} onChange={(e) => setEmail(e.target.value)} />
        </label>
        <label className="field">
          <span>Country code</span>
          <input required value={country} onChange={(e) => setCountry(e.target.value)} />
        </label>
        <label className="field">
          <span>Phone</span>
          <input required value={phone} onChange={(e) => setPhone(e.target.value)} placeholder="8 digits for Oman" />
        </label>
        <label className="field span-2">
          <span>Initial password</span>
          <input type="password" required minLength={9} maxLength={16} value={password} onChange={(e) => setPassword(e.target.value)} />
        </label>
      </div>
      <p className="hint">9–16 characters, upper, lower, number, and one of ~*!@#$%_+?.:;&#123;&#125;</p>
      <button className="btn btn-primary" style={{ width: "auto" }} disabled={busy}>
        {busy ? "Creating…" : "Create user"}
      </button>
    </form>
  );
}
