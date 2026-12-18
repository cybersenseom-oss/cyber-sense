import { FormEvent, useEffect, useState } from "react";
import { api, errorMessage, type AuditItem } from "../api";

type AuditList = { items: AuditItem[]; total: number; page: number; page_size: number };

export function LogsPage() {
  const [query, setQuery] = useState("");
  const [action, setAction] = useState("");
  const [page, setPage] = useState(1);
  const [data, setData] = useState<AuditList | null>(null);
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(true);

  async function load(nextPage = page) {
    setLoading(true);
    setError("");
    try {
      const params = new URLSearchParams({ q: query.trim(), action, page: String(nextPage), page_size: "20" });
      setData(await api<AuditList>(`/audit-logs?${params.toString()}`));
      setPage(nextPage);
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    void load(1);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const pages = data ? Math.max(1, Math.ceil(data.total / data.page_size)) : 1;

  return (
    <div className="card">
      <form
        className="toolbar"
        onSubmit={(event: FormEvent) => {
          event.preventDefault();
          void load(1);
        }}
      >
        <input placeholder="Search action or target id" value={query} onChange={(e) => setQuery(e.target.value)} />
        <select value={action} onChange={(e) => setAction(e.target.value)}>
          <option value="">All actions</option>
          <option value="admin.login">Admin login</option>
          <option value="user.create">User create</option>
          <option value="user.update">User update</option>
          <option value="user.soft_delete">Soft delete</option>
          <option value="user.password_reset">Password reset</option>
          <option value="account.erase">Erase</option>
        </select>
        <button className="btn btn-soft">Search</button>
      </form>
      {error ? <div className="alert">{error}</div> : null}
      {loading ? <div className="empty">Loading logs…</div> : null}
      {!loading && data && data.items.length === 0 ? <div className="empty">No matching audit events.</div> : null}
      {!loading && data && data.items.length > 0 ? (
        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>When</th>
                <th>Action</th>
                <th>Actor</th>
                <th>Target</th>
                <th>Meta</th>
              </tr>
            </thead>
            <tbody>
              {data.items.map((row) => (
                <tr key={row.id}>
                  <td>{new Date(row.created_at).toLocaleString()}</td>
                  <td>{row.action}</td>
                  <td>{row.actor_user_id ? row.actor_user_id.slice(0, 8) : "—"}</td>
                  <td>
                    {row.target_type} {row.target_id.slice(0, 8)}
                  </td>
                  <td className="hint">{JSON.stringify(row.metadata || {})}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      ) : null}
      <div className="pager">
        <span>{data ? `${data.total} events` : ""}</span>
        <button className="btn btn-ghost" disabled={page <= 1} onClick={() => void load(page - 1)}>
          Previous
        </button>
        <button className="btn btn-ghost" disabled={page >= pages} onClick={() => void load(page + 1)}>
          Next
        </button>
      </div>
    </div>
  );
}
