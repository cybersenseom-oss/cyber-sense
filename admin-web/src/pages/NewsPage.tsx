import { FormEvent, useEffect, useState } from "react";
import { api, errorMessage, type ManualNewsItem, type ManualNewsList } from "../api";

const PAGE_SIZE = 20;

type Draft = {
  id: string | null;
  title: string;
  content: string;
};

function when(value: string | null): string {
  if (!value) return "—";
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return value;
  return date.toLocaleString();
}

function preview(text: string): string {
  const clean = text.replace(/\s+/g, " ").trim();
  return clean.length > 160 ? `${clean.slice(0, 157)}…` : clean;
}

export function NewsPage() {
  const [items, setItems] = useState<ManualNewsItem[]>([]);
  const [total, setTotal] = useState(0);
  const [page, setPage] = useState(1);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState("");
  const [notice, setNotice] = useState("");
  const [draft, setDraft] = useState<Draft | null>(null);

  async function load(nextPage = page) {
    setLoading(true);
    setError("");
    try {
      const params = new URLSearchParams({
        source_type: "admin",
        page: String(nextPage),
        limit: String(PAGE_SIZE),
        sort: "newest",
      });
      const data = await api<ManualNewsList>(`/security-news?${params.toString()}`);
      setItems(data.items.filter((row) => row.source_type === "admin"));
      setTotal(data.total);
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

  function openCreate() {
    setError("");
    setNotice("");
    setDraft({ id: null, title: "", content: "" });
  }

  function openEdit(row: ManualNewsItem) {
    setError("");
    setNotice("");
    setDraft({ id: row.id, title: row.title, content: row.description });
  }

  async function save(event: FormEvent) {
    event.preventDefault();
    if (!draft) return;
    const title = draft.title.trim();
    const content = draft.content.trim();
    if (!title || !content) {
      setError("Title and body are required.");
      return;
    }
    setSaving(true);
    setError("");
    setNotice("");
    try {
      if (draft.id) {
        await api(`/security-news/${draft.id}`, { method: "PATCH", body: JSON.stringify({ title, content }) });
        setNotice("News updated.");
      } else {
        await api("/security-news", { method: "POST", body: JSON.stringify({ title, content }) });
        setNotice("News added. It appears in the app with the automatic feed.");
      }
      setDraft(null);
      await load(draft.id ? page : 1);
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setSaving(false);
    }
  }

  async function remove(row: ManualNewsItem) {
    if (!window.confirm(`Delete “${row.title}”? Automatic news is not affected.`)) return;
    setError("");
    setNotice("");
    try {
      await api(`/security-news/${row.id}`, { method: "DELETE" });
      setNotice("News deleted.");
      const nextPage = items.length === 1 && page > 1 ? page - 1 : page;
      await load(nextPage);
    } catch (err) {
      setError(errorMessage(err));
    }
  }

  const pages = Math.max(1, Math.ceil(total / PAGE_SIZE));

  return (
    <>
      {error ? <div className="alert">{error}</div> : null}
      {notice ? <div className="ok">{notice}</div> : null}
      <div className="card">
        <h3 style={{ marginTop: 0 }}>Manual news</h3>
        <p className="hint">
          External cybersecurity news keeps updating on its own. Posts you add here are published by Cyber Sense and show up in the app with that feed. Only these manual posts can be edited or deleted.
        </p>
        <div className="toolbar">
          <button className="btn btn-primary" style={{ width: "auto" }} type="button" onClick={openCreate}>
            Add news
          </button>
          <button className="btn btn-ghost" type="button" onClick={() => void load(page)}>
            Refresh
          </button>
        </div>
        {loading ? <div className="empty">Loading news…</div> : null}
        {!loading && items.length === 0 ? <div className="empty">No manual news yet.</div> : null}
        {!loading && items.length > 0 ? (
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Title</th>
                  <th>Body</th>
                  <th>Published</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                {items.map((row) => (
                  <tr key={row.id}>
                    <td className="wrap">{row.title}</td>
                    <td className="wrap">{preview(row.description)}</td>
                    <td>{when(row.published_at)}</td>
                    <td>
                      <div className="actions">
                        <button className="btn btn-soft" type="button" onClick={() => openEdit(row)}>
                          Edit
                        </button>
                        <button className="btn btn-danger" type="button" onClick={() => void remove(row)}>
                          Delete
                        </button>
                      </div>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}
        {total > PAGE_SIZE ? (
          <div className="pager">
            <button className="btn btn-ghost" type="button" disabled={page <= 1} onClick={() => void load(page - 1)}>
              Previous
            </button>
            <span>
              {page} / {pages}
            </span>
            <button className="btn btn-ghost" type="button" disabled={page >= pages} onClick={() => void load(page + 1)}>
              Next
            </button>
          </div>
        ) : null}
      </div>
      {draft ? (
        <div className="modal-back" onClick={() => setDraft(null)}>
          <form className="modal" onClick={(event) => event.stopPropagation()} onSubmit={(event) => void save(event)}>
            <h3 style={{ marginTop: 0 }}>{draft.id ? "Edit news" : "Add news"}</h3>
            <label className="field">
              <span>Title</span>
              <input maxLength={200} value={draft.title} onChange={(event) => setDraft({ ...draft, title: event.target.value })} required />
            </label>
            <label className="field">
              <span>Body</span>
              <textarea maxLength={8000} value={draft.content} onChange={(event) => setDraft({ ...draft, content: event.target.value })} required />
            </label>
            <div className="actions">
              <button className="btn btn-primary" style={{ width: "auto" }} disabled={saving}>
                {saving ? "Saving…" : "Save"}
              </button>
              <button className="btn btn-ghost" type="button" onClick={() => setDraft(null)}>
                Cancel
              </button>
            </div>
          </form>
        </div>
      ) : null}
    </>
  );
}
