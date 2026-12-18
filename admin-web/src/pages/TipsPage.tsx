import { FormEvent, useEffect, useState } from "react";
import { api, errorMessage, type TipItem, type TipList } from "../api";

type Draft = {
  id: string | null;
  title: string;
  body: string;
  language: string;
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

const builtinTips: Array<Pick<TipItem, "title" | "body" | "language">> = [
  {
    language: "en",
    title: "Be Careful with Emails",
    body: "A message can use a familiar company name and still be fake. Look at the full sender address before you trust it, and leave any file you were not expecting unopened.\n\nCheck the full sender address.\nDo not open unexpected attachments.\nNever send a password or a one-time code.",
  },
  {
    language: "en",
    title: "Check Links Before Clicking",
    body: "A link can hide a different website behind a short or familiar-looking address. Read the full address before you open it, especially in a message you did not expect.\n\nRead the full address before you tap.\nPrefer the site you already know how to open.\nLeave the page if it asks for a password unexpectedly.",
  },
  {
    language: "en",
    title: "Keep Your Information Private",
    body: "Passwords, codes, identity numbers, and card details do not belong in a chat, an email, or a form you did not open yourself.\n\nDo not send passwords or one-time codes.\nKeep identity and card numbers off public posts.\nUse a unique password for important accounts.",
  },
  {
    language: "en",
    title: "Download from Trusted Sources",
    body: "Files from an unknown page or an unexpected message can carry harmful software. Use the official store or the organization's own website.\n\nUse the official app store when one exists.\nDo not install a file sent by someone you do not know.\nClose the page if the download starts on its own.",
  },
  {
    language: "en",
    title: "Keep Your Devices Updated",
    body: "Updates close known holes in the system and in apps. Install them from the device settings or the official store, not from a link in a message.\n\nTurn on updates for the system and important apps.\nInstall updates from the official store.\nIgnore update files sent by email.",
  },
  {
    language: "en",
    title: "Watch for Fake WhatsApp Codes",
    body: "Scammers copy familiar names and ask you to tap a link or share a code. Cyber Sense only sends a code after you request it in the app.\n\nNever share a one-time code from a chat.\nIgnore urgent login or money requests.\nOpen the app yourself instead of tapping a message link.",
  },
];

export function TipsPage() {
  const [items, setItems] = useState<TipItem[]>([]);
  const language = "all";
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState("");
  const [notice, setNotice] = useState("");
  const [draft, setDraft] = useState<Draft | null>(null);

  async function load(nextLanguage = language) {
    setLoading(true);
    setError("");
    try {
      const params = new URLSearchParams();
      if (nextLanguage !== "all") params.set("language", nextLanguage);
      const query = params.toString();
      const data = await api<TipList>(`/tips${query ? `?${query}` : ""}`);
      setItems(data.items);
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    void load("all");
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  function openCreate() {
    setError("");
    setNotice("");
    setDraft({ id: null, title: "", body: "", language: language === "ar" ? "ar" : "en" });
  }

  function openEdit(row: TipItem) {
    setError("");
    setNotice("");
    setDraft({ id: row.id, title: row.title, body: row.body, language: row.language });
  }

  async function save(event: FormEvent) {
    event.preventDefault();
    if (!draft) return;
    const title = draft.title.trim();
    const body = draft.body.trim();
    if (!title || !body) {
      setError("Title and body are required.");
      return;
    }
    setSaving(true);
    setError("");
    setNotice("");
    try {
      const payload = { title, body, language: draft.language };
      if (draft.id) {
        await api(`/tips/${draft.id}`, { method: "PATCH", body: JSON.stringify(payload) });
        setNotice("Tip updated.");
      } else {
        await api("/tips", { method: "POST", body: JSON.stringify(payload) });
        setNotice("Tip added.");
      }
      setDraft(null);
      await load(language);
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setSaving(false);
    }
  }

  async function remove(row: TipItem) {
    if (!window.confirm(`Delete “${row.title}”?`)) return;
    setError("");
    setNotice("");
    try {
      await api(`/tips/${row.id}`, { method: "DELETE" });
      setNotice("Tip deleted.");
      await load(language);
    } catch (err) {
      setError(errorMessage(err));
    }
  }

  return (
    <>
      {error ? <div className="alert">{error}</div> : null}
      {notice ? <div className="ok">{notice}</div> : null}
      <div className="card">
        <h3 style={{ marginTop: 0 }}>Security tips</h3>
        <p className="hint">
          These are the security tips shown in the app. Add, edit, or delete a published tip. The built-in tips stay visible until you publish your own.
        </p>
        <div className="toolbar">
          <button className="btn btn-primary" style={{ width: "auto" }} type="button" onClick={openCreate}>
            Add tip
          </button>
          <button className="btn btn-ghost" type="button" onClick={() => void load(language)}>
            Refresh
          </button>
        </div>
        {loading ? <div className="empty">Loading tips…</div> : null}
        {!loading && items.length === 0 ? (
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Title</th>
                  <th>Body</th>
                  <th>Language</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                {builtinTips.map((row) => (
                  <tr key={row.title}>
                    <td className="wrap">{row.title}</td>
                    <td className="wrap">{preview(row.body)}</td>
                    <td>English</td>
                    <td>
                      <div className="actions">
                        <button
                          className="btn btn-soft"
                          type="button"
                          onClick={() => setDraft({ id: null, title: row.title, body: row.body, language: row.language })}
                        >
                          Edit
                        </button>
                        <button className="btn btn-danger" type="button" onClick={() => setNotice("This built-in tip stays until you save your own copy with Edit.")}>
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
        {!loading && items.length > 0 ? (
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Title</th>
                  <th>Body</th>
                  <th>Language</th>
                  <th>Updated</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                {items.map((row) => (
                  <tr key={row.id}>
                    <td className="wrap">{row.title}</td>
                    <td className="wrap">{preview(row.body)}</td>
                    <td>{row.language === "ar" ? "Arabic" : "English"}</td>
                    <td>{when(row.updated_at || row.created_at)}</td>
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
      </div>
      {draft ? (
        <div className="modal-back" onClick={() => setDraft(null)}>
          <form className="modal" onClick={(event) => event.stopPropagation()} onSubmit={(event) => void save(event)}>
            <h3 style={{ marginTop: 0 }}>{draft.id ? "Edit tip" : "Add tip"}</h3>
            <label className="field">
              <span>Title</span>
              <input maxLength={160} value={draft.title} onChange={(event) => setDraft({ ...draft, title: event.target.value })} required />
            </label>
            <label className="field">
              <span>Body</span>
              <textarea maxLength={8000} value={draft.body} onChange={(event) => setDraft({ ...draft, body: event.target.value })} required />
            </label>
            <label className="field">
              <span>Language</span>
              <select value={draft.language} onChange={(event) => setDraft({ ...draft, language: event.target.value })}>
                <option value="en">English</option>
                <option value="ar">Arabic</option>
              </select>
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
