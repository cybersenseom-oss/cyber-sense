import { useEffect, useState } from "react";
import { Link } from "react-router-dom";
import { api, errorMessage, type AuditItem, type UserList, type UserStats } from "../api";

export function DashboardPage() {
  const [stats, setStats] = useState<UserStats | null>(null);
  const [recent, setRecent] = useState<UserList | null>(null);
  const [logs, setLogs] = useState<AuditItem[]>([]);
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    let cancelled = false;
    async function load() {
      setError("");
      try {
        const [nextStats, users, audit] = await Promise.all([
          api<UserStats>("/users/stats"),
          api<UserList>("/users?page=1&page_size=8"),
          api<{ items: AuditItem[] }>("/audit-logs?page=1&page_size=8"),
        ]);
        if (!cancelled) {
          setStats(nextStats);
          setRecent(users);
          setLogs(audit.items);
        }
      } catch (err) {
        if (!cancelled) setError(errorMessage(err));
      } finally {
        if (!cancelled) setLoading(false);
      }
    }
    void load();
    return () => {
      cancelled = true;
    };
  }, []);

  if (loading) return <div className="empty">Loading live statistics…</div>;
  if (error) return <div className="alert">{error}</div>;
  if (!stats) return <div className="empty">No statistics available.</div>;

  const cards = [
    ["Total users", stats.total],
    ["Active", stats.active],
    ["New (7 days)", stats.new_7d],
  ] as const;

  return (
    <>
      <div className="manage-grid">
        <Link to="/news" className="card manage-card">
          <div className="label">News</div>
          <strong>Manual news</strong>
          <p className="hint">Add, edit, or delete news you publish. Automatic news stays on its own.</p>
          <span className="actions">
            <span className="pill pill-ok">Add</span>
            <span className="pill pill-mute">Edit</span>
            <span className="pill pill-bad">Delete</span>
          </span>
        </Link>
        <Link to="/tips" className="card manage-card">
          <div className="label">Security tips</div>
          <strong>Tips</strong>
          <p className="hint">Add, edit, or delete the security tips shown in the app.</p>
          <span className="actions">
            <span className="pill pill-ok">Add</span>
            <span className="pill pill-mute">Edit</span>
            <span className="pill pill-bad">Delete</span>
          </span>
        </Link>
      </div>
      <div className="cards" style={{ gridTemplateColumns: "repeat(auto-fit, minmax(160px, 1fr))" }}>
        {cards.map(([label, value]) => (
          <div className="card" key={label}>
            <div className="label">{label}</div>
            <div className="value">{value}</div>
          </div>
        ))}
      </div>
      <div className="card">
        <div style={{ display: "flex", justifyContent: "space-between", marginBottom: 12 }}>
          <strong>Recent registrations</strong>
          <Link to="/users">View all</Link>
        </div>
        {recent?.items.length ? (
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Name</th>
                  <th>Email</th>
                  <th>Status</th>
                  <th>Joined</th>
                </tr>
              </thead>
              <tbody>
                {recent.items.map((user) => (
                  <tr key={user.id}>
                    <td>
                      <Link to={`/users/${user.id}`}>{user.full_name}</Link>
                    </td>
                    <td>{user.email}</td>
                    <td>
                      <StatusPills user={user} />
                    </td>
                    <td>{new Date(user.created_at).toLocaleString()}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : (
          <div className="empty">No users yet.</div>
        )}
      </div>
      <div className="card">
        <div style={{ display: "flex", justifyContent: "space-between", marginBottom: 12 }}>
          <strong>Recent administrative activity</strong>
          <Link to="/logs">Open logs</Link>
        </div>
        {logs.length ? (
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Action</th>
                  <th>Target</th>
                  <th>When</th>
                </tr>
              </thead>
              <tbody>
                {logs.map((row) => (
                  <tr key={row.id}>
                    <td>{row.action}</td>
                    <td>{row.target_type}:{row.target_id.slice(0, 8)}</td>
                    <td>{new Date(row.created_at).toLocaleString()}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : (
          <div className="empty">No audit events yet.</div>
        )}
      </div>
    </>
  );
}

export function StatusPills({ user }: { user: { is_active: boolean; is_banned: boolean; is_verified: boolean; role: string } }) {
  return (
    <span className="actions">
      {user.is_banned ? <span className="pill pill-bad">Banned</span> : user.is_active ? <span className="pill pill-ok">Active</span> : <span className="pill pill-warn">Inactive</span>}
      <span className="pill pill-mute">{user.role}</span>
    </span>
  );
}
