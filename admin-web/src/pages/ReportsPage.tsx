import { useEffect, useMemo, useState } from "react";
import { api, errorMessage, type UserList, type UserPublic } from "../api";

type ScanItem = {
  id: string;
  kind: string;
  preview: string;
  level: string;
  verdict: string;
  findings: string[];
  summary: string;
  created_at: string;
  user_id?: string | null;
  user_name?: string | null;
  user_email?: string | null;
};

type RangeKey = "week" | "month" | "all";
type TabKey = "overview" | "links" | "emails" | "trend";

const DOMAIN_CODES = new Set(["ipHost", "punycode", "notHttps", "userInfo", "manySubdomains"]);

export function ReportsPage() {
  const [items, setItems] = useState<ScanItem[]>([]);
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(true);
  const [range, setRange] = useState<RangeKey>("week");
  const [tab, setTab] = useState<TabKey>("overview");
  const [showAll, setShowAll] = useState(false);
  const [users, setUsers] = useState<UserPublic[]>([]);
  const [userId, setUserId] = useState("all");
  const [query, setQuery] = useState("");
  const [deletingId, setDeletingId] = useState("");
  const [deleteError, setDeleteError] = useState("");

  useEffect(() => {
    let cancelled = false;
    async function load() {
      setError("");
      try {
        const [scans, people] = await Promise.all([api<{ items: ScanItem[] }>("/admin/scans"), loadUsers()]);
        if (!cancelled) {
          setItems(scans.items);
          setUsers(people);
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

  const people = useMemo(() => peopleFrom(items, users), [items, users]);
  const selected = people.find((user) => user.id === userId) ?? null;
  const matches = useMemo(() => searchPeople(people, query), [people, query]);
  const scoped = useMemo(() => (userId === "all" ? items : items.filter((item) => item.user_id === userId)), [items, userId]);
  const visible = useMemo(() => filterScans(scoped, range, tab), [scoped, range, tab]);
  const safe = visible.filter((item) => item.level === "low").length;
  const threats = visible.filter((item) => item.level !== "low").length;
  const emails = visible.filter((item) => item.kind === "email").length;
  const buckets = useMemo(() => countBuckets(visible), [visible]);
  const recent = showAll ? visible : visible.slice(0, 4);

  function chooseUser(next: string) {
    setUserId(next);
    setQuery("");
    setShowAll(false);
  }

  async function removeLink(item: ScanItem) {
    if (item.kind !== "link") return;
    if (!window.confirm("Delete this link check?")) return;
    setDeletingId(item.id);
    setDeleteError("");
    try {
      await api<void>(`/admin/scans/${item.id}`, { method: "DELETE" });
      setItems((rows) => rows.filter((row) => row.id !== item.id));
    } catch (err) {
      setDeleteError(errorMessage(err));
    } finally {
      setDeletingId("");
    }
  }

  if (loading) return <div className="empty">Loading reports…</div>;
  if (error) return <div className="alert">{error}</div>;

  return (
    <>
      <div className="toolbar">
        {(["overview", "links", "emails", "trend"] as const).map((key) => (
          <button key={key} className={`btn ${tab === key ? "btn-primary" : "btn-soft"}`} style={{ width: "auto" }} onClick={() => { setTab(key); setShowAll(false); }}>
            {tabLabel(key)}
          </button>
        ))}
        <select value={range} onChange={(event) => setRange(event.target.value as RangeKey)} aria-label="Period">
          <option value="week">Last 7 days</option>
          <option value="month">Last 30 days</option>
          <option value="all">All time</option>
        </select>
      </div>

      <div className="card">
        <div className="label">Find a user</div>
        <div className="user-search">
          <input
            value={query}
            onChange={(event) => setQuery(event.target.value)}
            onKeyDown={(event) => {
              if (event.key === "Enter" && matches[0]) chooseUser(matches[0].id);
            }}
            placeholder="Search by name or email"
            aria-label="Search users"
          />
          {query.trim() ? (
            matches.length ? (
              <div className="user-results">
                {matches.map((person) => (
                  <button key={person.id} type="button" className="btn user-result" onClick={() => chooseUser(person.id)}>
                    {person.name}
                    {person.email ? <small>{person.email}</small> : null}
                  </button>
                ))}
              </div>
            ) : (
              <div className="hint">No matching user.</div>
            )
          ) : (
            <div className="hint">Type a name or email to open that user’s report.</div>
          )}
          {selected ? (
            <div className="user-selected">
              <span>
                <strong>{selected.name}</strong>
                {selected.email ? <small>{selected.email}</small> : null}
              </span>
              <button type="button" className="btn btn-ghost" style={{ width: "auto" }} onClick={() => chooseUser("all")}>
                All users
              </button>
            </div>
          ) : null}
        </div>
      </div>

      <div className="card">
        <div className="label">{selected ? `Report for ${selected.name}` : "Security Summary"}</div>
        {selected?.email ? <div className="hint" style={{ marginTop: 6 }}>{selected.email}</div> : null}
        <div className="cards" style={{ marginTop: 14 }}>
          <Stat label="Total Scans" value={visible.length} />
          <Stat label="Safe" value={safe} />
          <Stat label="Threats" value={threats} />
          <Stat label="Email Scans" value={emails} />
        </div>
      </div>

      {tab === "trend" ? (
        <div className="card">
          <div className="label">Risk Trend</div>
          <Trend items={visible} />
        </div>
      ) : (
        <div className="card">
          <div className="label">Threats by Type</div>
          <div className="threat-row">
            <Donut phishing={buckets.phishing} domains={buckets.domains} emails={buckets.emails} />
            <div className="threat-list">
              <TypeRow color="#fb7185" label="Phishing Links" value={buckets.phishing} total={buckets.total} />
              <TypeRow color="#fbbf24" label="Malicious Domains" value={buckets.domains} total={buckets.total} />
              <TypeRow color="#67e8f9" label="Suspicious Emails" value={buckets.emails} total={buckets.total} />
            </div>
          </div>
        </div>
      )}

      <div className="card">
        <div style={{ display: "flex", justifyContent: "space-between", marginBottom: 12 }}>
          <strong>Recent Reports</strong>
          {visible.length > 4 ? (
            <button className="btn btn-ghost" style={{ width: "auto", padding: 0 }} onClick={() => setShowAll((value) => !value)}>
              {showAll ? "Show less" : "View All"}
            </button>
          ) : null}
        </div>
        {deleteError ? <div className="alert">{deleteError}</div> : null}
        {recent.length ? (
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>When</th>
                  {userId === "all" ? <th>User</th> : null}
                  <th>Type</th>
                  <th>Result</th>
                  <th>Check</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                {recent.map((item) => (
                  <tr key={item.id}>
                    <td>{new Date(item.created_at).toLocaleString()}</td>
                    {userId === "all" ? (
                      <td>
                        {item.user_id ? (
                          <button type="button" className="btn btn-ghost" style={{ padding: 0 }} onClick={() => chooseUser(item.user_id || "all")}>
                            {item.user_name || item.user_email || "User"}
                          </button>
                        ) : (
                          "Guest"
                        )}
                      </td>
                    ) : null}
                    <td>{item.kind === "email" ? "Email" : "Link"}</td>
                    <td>
                      <span className={`pill ${item.level === "low" ? "pill-ok" : "pill-bad"}`}>{item.verdict}</span>
                    </td>
                    <td className="wrap">{item.preview || item.summary}</td>
                    <td>
                      {item.kind === "link" ? (
                        <button
                          type="button"
                          className="btn btn-danger"
                          style={{ width: "auto", padding: "6px 10px" }}
                          disabled={deletingId === item.id}
                          onClick={() => void removeLink(item)}
                        >
                          Delete
                        </button>
                      ) : null}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : (
          <div className="empty">No checks in this period.</div>
        )}
      </div>
    </>
  );
}

function Stat({ label, value }: { label: string; value: number }) {
  return (
    <div className="card" style={{ padding: 14 }}>
      <div className="label">{label}</div>
      <div className="value">{value}</div>
    </div>
  );
}

function TypeRow({ color, label, value, total }: { color: string; label: string; value: number; total: number }) {
  const share = total === 0 ? 0 : Math.round((value / total) * 100);
  return (
    <div className="type-row">
      <span className="dot" style={{ background: color }} />
      <span>{label}</span>
      <strong>{value}</strong>
      <span className="hint">{share}%</span>
    </div>
  );
}

function Donut({ phishing, domains, emails }: { phishing: number; domains: number; emails: number }) {
  const total = phishing + domains + emails;
  const gradient =
    total === 0
      ? "rgba(148, 163, 184, 0.25) 0 100%"
      : [
          `#fb7185 0 ${(phishing / total) * 100}%`,
          `#fbbf24 ${(phishing / total) * 100}% ${((phishing + domains) / total) * 100}%`,
          `#67e8f9 ${((phishing + domains) / total) * 100}% 100%`,
        ].join(", ");
  return (
    <div className="donut" style={{ background: `conic-gradient(${gradient})` }}>
      <div>
        <strong>{total}</strong>
        <span>Threats</span>
      </div>
    </div>
  );
}

function Trend({ items }: { items: ScanItem[] }) {
  const days = lastDays(7).map((day) => {
    const count = items.filter((item) => item.level !== "low" && sameDay(new Date(item.created_at), day)).length;
    return { day, count };
  });
  const max = Math.max(1, ...days.map((item) => item.count));
  return (
    <div className="trend">
      {days.map((item) => (
        <div key={item.day.toISOString()} className="trend-col">
          <div className="trend-bar" style={{ height: `${Math.max(6, (item.count / max) * 120)}px` }} />
          <span>{item.day.toLocaleDateString(undefined, { weekday: "short" })}</span>
          <strong>{item.count}</strong>
        </div>
      ))}
    </div>
  );
}

async function loadUsers(): Promise<UserPublic[]> {
  const first = await api<UserList>("/users?page=1&page_size=100&status=all");
  const rows = [...first.items];
  const pages = Math.min(5, Math.ceil(first.total / first.page_size));
  for (let page = 2; page <= pages; page += 1) {
    const next = await api<UserList>(`/users?page=${page}&page_size=100&status=all`);
    rows.push(...next.items);
  }
  return rows.sort((left, right) => left.full_name.localeCompare(right.full_name));
}

type Person = { id: string; name: string; email: string };

function searchPeople(people: Person[], query: string): Person[] {
  const needle = query.trim().toLowerCase();
  if (!needle) return [];
  return people
    .filter((person) => person.name.toLowerCase().includes(needle) || person.email.toLowerCase().includes(needle))
    .slice(0, 8);
}

function peopleFrom(items: ScanItem[], directory: UserPublic[]): Person[] {
  const people = new Map<string, Person>();
  for (const user of directory) {
    people.set(user.id, { id: user.id, name: user.full_name || user.email, email: user.email });
  }
  for (const item of items) {
    if (!item.user_id || people.has(item.user_id)) continue;
    people.set(item.user_id, {
      id: item.user_id,
      name: item.user_name || item.user_email || "User",
      email: item.user_email || "",
    });
  }
  return [...people.values()].sort((left, right) => left.name.localeCompare(right.name));
}

function filterScans(items: ScanItem[], range: RangeKey, tab: TabKey): ScanItem[] {
  const now = Date.now();
  const cutoff = range === "week" ? now - 7 * 86400000 : range === "month" ? now - 30 * 86400000 : null;
  return items.filter((item) => {
    if (cutoff !== null && new Date(item.created_at).getTime() < cutoff) return false;
    if (tab === "links" && item.kind !== "link") return false;
    if (tab === "emails" && item.kind !== "email") return false;
    return true;
  });
}

function countBuckets(items: ScanItem[]) {
  const buckets = { phishing: 0, domains: 0, emails: 0, total: 0 };
  for (const item of items) {
    if (item.level === "low" || item.level === "blocked" || item.findings.includes("blockedTarget")) continue;
    buckets.total += 1;
    if (item.kind === "email") buckets.emails += 1;
    else if (item.findings.some((code) => DOMAIN_CODES.has(code))) buckets.domains += 1;
    else buckets.phishing += 1;
  }
  return buckets;
}

function tabLabel(tab: TabKey): string {
  if (tab === "links") return "Links";
  if (tab === "emails") return "Emails";
  if (tab === "trend") return "Risk Trend";
  return "Overview";
}

function lastDays(count: number): Date[] {
  const days: Date[] = [];
  const today = new Date();
  today.setHours(0, 0, 0, 0);
  for (let offset = count - 1; offset >= 0; offset -= 1) {
    const day = new Date(today);
    day.setDate(today.getDate() - offset);
    days.push(day);
  }
  return days;
}

function sameDay(left: Date, right: Date): boolean {
  return left.getFullYear() === right.getFullYear() && left.getMonth() === right.getMonth() && left.getDate() === right.getDate();
}
