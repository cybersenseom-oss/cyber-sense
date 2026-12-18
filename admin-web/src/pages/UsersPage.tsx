import { FormEvent, useEffect, useState } from "react";
import { Link } from "react-router-dom";
import { api, errorMessage, type UserList, type UserPublic } from "../api";
import { StatusPills } from "./DashboardPage";

export function UsersPage() {
  const [query, setQuery] = useState("");
  const [status, setStatus] = useState("all");
  const [verified, setVerified] = useState("all");
  const [sort, setSort] = useState("newest");
  const [page, setPage] = useState(1);
  const [data, setData] = useState<UserList | null>(null);
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(true);

  async function load(nextPage = page) {
    setLoading(true);
    setError("");
    try {
      const params = new URLSearchParams({
        q: query.trim(),
        status,
        verified,
        sort,
        page: String(nextPage),
        page_size: "20",
      });
      setData(await api<UserList>(`/users?${params.toString()}`));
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

  function onSearch(event: FormEvent) {
    event.preventDefault();
    void load(1);
  }

  const pages = data ? Math.max(1, Math.ceil(data.total / data.page_size)) : 1;

  return (
    <div className="card">
      <form className="toolbar" onSubmit={onSearch}>
        <input placeholder="Search name, email, or phone" value={query} onChange={(e) => setQuery(e.target.value)} />
        <select value={status} onChange={(e) => setStatus(e.target.value)}>
          <option value="all">All statuses</option>
          <option value="active">Active</option>
          <option value="inactive">Inactive</option>
          <option value="banned">Banned</option>
        </select>
        <select value={verified} onChange={(e) => setVerified(e.target.value)}>
          <option value="all">All verification</option>
          <option value="verified">Verified</option>
          <option value="unverified">Unverified</option>
        </select>
        <select value={sort} onChange={(e) => setSort(e.target.value)}>
          <option value="newest">Newest first</option>
          <option value="oldest">Oldest first</option>
        </select>
        <button className="btn btn-soft" type="submit">
          Search
        </button>
        <button className="btn btn-ghost" type="button" onClick={() => void load(page)}>
          Refresh
        </button>
        <Link to="/users/new" className="btn btn-primary" style={{ width: "auto", textAlign: "center" }}>
          Add user
        </Link>
      </form>
      {error ? <div className="alert">{error}</div> : null}
      {loading ? <div className="empty">Loading users…</div> : null}
      {!loading && data && data.items.length === 0 ? <div className="empty">No users match these filters.</div> : null}
      {!loading && data && data.items.length > 0 ? (
        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Name</th>
                <th>Email</th>
                <th>Phone</th>
                <th>Status</th>
                <th>Joined</th>
                <th>Last login</th>
              </tr>
            </thead>
            <tbody>
              {data.items.map((user: UserPublic) => (
                <tr key={user.id}>
                  <td>
                    <Link to={`/users/${user.id}`}>{user.full_name}</Link>
                    <div className="hint">{user.id}</div>
                  </td>
                  <td>{user.email}</td>
                  <td>{user.phone_e164}</td>
                  <td>
                    <StatusPills user={user} />
                  </td>
                  <td>{new Date(user.created_at).toLocaleString()}</td>
                  <td>{user.last_login_at ? new Date(user.last_login_at).toLocaleString() : "—"}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      ) : null}
      <div className="pager">
        <span>
          {data ? `${data.total} users` : ""} · page {page} / {pages}
        </span>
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
