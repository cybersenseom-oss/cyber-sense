import { FormEvent, useEffect, useState } from "react";
import { Link, useNavigate, useParams } from "react-router-dom";
import { api, errorMessage, type UserPublic } from "../api";
import { useAuth } from "../auth";
import { StatusPills } from "./DashboardPage";

export function UserDetailPage() {
  const { id } = useParams();
  const navigate = useNavigate();
  const { user: admin } = useAuth();
  const [user, setUser] = useState<UserPublic | null>(null);
  const [error, setError] = useState("");
  const [notice, setNotice] = useState("");
  const [busy, setBusy] = useState(false);
  const [fullName, setFullName] = useState("");
  const [email, setEmail] = useState("");
  const [country, setCountry] = useState("+968");
  const [phone, setPhone] = useState("");
  const [password, setPassword] = useState("");
  const [confirmDelete, setConfirmDelete] = useState(false);

  async function load() {
    if (!id) return;
    setError("");
    const row = await api<UserPublic>(`/users/${id}`);
    setUser(row);
    setFullName(row.full_name);
    setEmail(row.email);
    setCountry(row.country_code);
    setPhone(row.phone_national);
  }

  useEffect(() => {
    void load().catch((err) => setError(errorMessage(err)));
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [id]);

  async function save(event: FormEvent) {
    event.preventDefault();
    if (!id) return;
    setBusy(true);
    setError("");
    setNotice("");
    try {
      const row = await api<UserPublic>(`/users/${id}`, {
        method: "PATCH",
        body: JSON.stringify({ full_name: fullName, email, country_code: country, phone }),
      });
      setUser(row);
      setNotice("User updated.");
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  async function patch(body: Record<string, unknown>) {
    if (!id) return;
    setBusy(true);
    setError("");
    setNotice("");
    try {
      const row = await api<UserPublic>(`/users/${id}`, { method: "PATCH", body: JSON.stringify(body) });
      setUser(row);
      setNotice("Account updated.");
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  async function resetPassword(event: FormEvent) {
    event.preventDefault();
    if (!id) return;
    setBusy(true);
    setError("");
    setNotice("");
    try {
      await api(`/users/${id}/reset-password`, { method: "POST", body: JSON.stringify({ new_password: password }) });
      setPassword("");
      setNotice("Password replaced. Existing sessions were revoked.");
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  async function softDelete() {
    if (!id) return;
    setBusy(true);
    try {
      await api(`/users/${id}`, { method: "PATCH", body: JSON.stringify({ deleted: true }) });
      navigate("/users");
    } catch (err) {
      setError(errorMessage(err));
      setBusy(false);
    }
  }

  if (error && !user) return <div className="alert">{error}</div>;
  if (!user) return <div className="empty">Loading user…</div>;
  const self = admin?.id === user.id;

  return (
    <>
      <Link to="/users">← Users</Link>
      {error ? <div className="alert">{error}</div> : null}
      {notice ? <div className="ok">{notice}</div> : null}
      <div className="card">
        <h3 style={{ marginTop: 0 }}>{user.full_name}</h3>
        <StatusPills user={user} />
        <p className="hint">ID {user.id} · joined {new Date(user.created_at).toLocaleString()}</p>
        <p className="hint">Last login {user.last_login_at ? new Date(user.last_login_at).toLocaleString() : "never"}</p>
      </div>
      <form className="card" onSubmit={(event) => void save(event)}>
        <h3 style={{ marginTop: 0 }}>Profile</h3>
        <div className="form-grid">
          <label className="field">
            <span>Full name</span>
            <input required minLength={2} maxLength={80} value={fullName} onChange={(e) => setFullName(e.target.value)} />
          </label>
          <label className="field">
            <span>Email</span>
            <input type="email" required value={email} onChange={(e) => setEmail(e.target.value)} />
          </label>
          <label className="field">
            <span>Country code</span>
            <input required value={country} onChange={(e) => setCountry(e.target.value)} />
          </label>
          <label className="field">
            <span>Phone</span>
            <input required value={phone} onChange={(e) => setPhone(e.target.value)} />
          </label>
        </div>
        <button className="btn btn-primary" style={{ width: "auto" }} disabled={busy || self}>
          Save changes
        </button>
        {self ? <p className="hint">Use Settings to change your own profile.</p> : null}
      </form>
      <div className="card">
        <h3 style={{ marginTop: 0 }}>Account status</h3>
        <div className="actions">
          <button className="btn btn-soft" disabled={busy || self} onClick={() => void patch({ role: user.role === "admin" ? "user" : "admin" })}>
            Role: {user.role === "admin" ? "Make user" : "Make admin"}
          </button>
        </div>
      </div>
      <form className="card" onSubmit={(event) => void resetPassword(event)}>
        <h3 style={{ marginTop: 0 }}>Replace password</h3>
        <p className="hint">The current password is never retrieved. New passwords use Argon2id on the server. Sessions are revoked.</p>
        <label className="field">
          <span>New password</span>
          <input type="password" minLength={9} maxLength={16} value={password} onChange={(e) => setPassword(e.target.value)} required />
        </label>
        <button className="btn btn-primary" style={{ width: "auto" }} disabled={busy || self || user.role === "admin"}>
          Set new password
        </button>
      </form>
      <div className="card">
        <h3 style={{ marginTop: 0 }}>Delete</h3>
        <button className="btn btn-danger" disabled={busy || self} onClick={() => setConfirmDelete(true)}>
          Delete
        </button>
      </div>
      {confirmDelete ? (
        <div className="modal-back">
          <div className="modal">
            <h3>Delete {user.full_name}?</h3>
            <p className="hint">The account is disabled and removed from active use.</p>
            <div className="actions">
              <button className="btn btn-danger" onClick={() => void softDelete()}>
                Delete
              </button>
              <button className="btn btn-ghost" onClick={() => setConfirmDelete(false)}>
                Cancel
              </button>
            </div>
          </div>
        </div>
      ) : null}
    </>
  );
}
