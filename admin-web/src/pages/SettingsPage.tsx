import { FormEvent, useState } from "react";
import { api, errorMessage } from "../api";
import { useAuth } from "../auth";

export function SettingsPage() {
  const { user, logout } = useAuth();
  const [fullName, setFullName] = useState(user?.full_name || "");
  const [country, setCountry] = useState(user?.country_code || "+968");
  const [phone, setPhone] = useState(user?.phone_national || "");
  const [currentPassword, setCurrentPassword] = useState("");
  const [newPassword, setNewPassword] = useState("");
  const [error, setError] = useState("");
  const [notice, setNotice] = useState("");

  async function saveProfile(event: FormEvent) {
    event.preventDefault();
    setError("");
    setNotice("");
    try {
      await api("/users/me", { method: "PATCH", body: JSON.stringify({ full_name: fullName, country_code: country, phone }) });
      setNotice("Profile updated.");
    } catch (err) {
      setError(errorMessage(err));
    }
  }

  async function savePassword(event: FormEvent) {
    event.preventDefault();
    setError("");
    setNotice("");
    try {
      await api("/users/me/password", { method: "POST", body: JSON.stringify({ current_password: currentPassword, new_password: newPassword }) });
      setCurrentPassword("");
      setNewPassword("");
      setNotice("Password updated. Other sessions stay until they expire or you log out.");
    } catch (err) {
      setError(errorMessage(err));
    }
  }

  return (
    <>
      {error ? <div className="alert">{error}</div> : null}
      {notice ? <div className="ok">{notice}</div> : null}
      <div className="card">
        <h3 style={{ marginTop: 0 }}>Administrator</h3>
        <p>{user?.full_name}</p>
        <p className="hint">{user?.email} · {user?.role}</p>
      </div>
      <form className="card" onSubmit={(event) => void saveProfile(event)}>
        <h3 style={{ marginTop: 0 }}>Your profile</h3>
        <div className="form-grid">
          <label className="field span-2">
            <span>Full name</span>
            <input value={fullName} onChange={(e) => setFullName(e.target.value)} required />
          </label>
          <label className="field">
            <span>Country code</span>
            <input value={country} onChange={(e) => setCountry(e.target.value)} required />
          </label>
          <label className="field">
            <span>Phone</span>
            <input value={phone} onChange={(e) => setPhone(e.target.value)} required />
          </label>
        </div>
        <button className="btn btn-primary" style={{ width: "auto" }}>
          Save profile
        </button>
      </form>
      <form className="card" onSubmit={(event) => void savePassword(event)}>
        <h3 style={{ marginTop: 0 }}>Change your password</h3>
        <label className="field">
          <span>Current password</span>
          <input type="password" value={currentPassword} onChange={(e) => setCurrentPassword(e.target.value)} required />
        </label>
        <label className="field">
          <span>New password</span>
          <input type="password" minLength={9} maxLength={16} value={newPassword} onChange={(e) => setNewPassword(e.target.value)} required />
        </label>
        <button className="btn btn-primary" style={{ width: "auto" }}>
          Update password
        </button>
      </form>
      <div className="card">
        <button className="btn btn-danger" onClick={() => void logout()}>
          Logout
        </button>
      </div>
    </>
  );
}
