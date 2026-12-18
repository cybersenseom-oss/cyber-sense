import { useState } from "react";
import { NavLink, Outlet, useLocation } from "react-router-dom";
import { useAuth } from "./auth";

const titles: Record<string, string> = {
  "/": "Dashboard",
  "/reports": "Reports",
  "/users": "Users",
  "/users/new": "Add user",
  "/logs": "Activity logs",
  "/news": "News",
  "/tips": "Security tips",
  "/settings": "Settings",
};

export function AppLayout() {
  const { user, logout } = useAuth();
  const location = useLocation();
  const [open, setOpen] = useState(false);
  const title = titles[location.pathname] || (location.pathname.startsWith("/users/") ? "User" : "Control panel");
  const viewingUser = location.pathname.startsWith("/users/") && location.pathname !== "/users/new";

  return (
    <div className="shell">
      <aside className={`sidebar ${open ? "open" : ""}`}>
        <div className="side-brand">
          <img src="/logo.png" alt="Cyber Sense" />
          <div>
            <strong>Cyber Sense</strong>
            <span>Control panel</span>
          </div>
        </div>
        <NavLink to="/" end className={({ isActive }) => `nav-link ${isActive ? "active" : ""}`} onClick={() => setOpen(false)}>
          Dashboard
        </NavLink>
        <NavLink to="/reports" className={({ isActive }) => `nav-link ${isActive ? "active" : ""}`} onClick={() => setOpen(false)}>
          Reports
        </NavLink>
        <NavLink to="/news" className={({ isActive }) => `nav-link ${isActive ? "active" : ""}`} onClick={() => setOpen(false)}>
          News
        </NavLink>
        <NavLink to="/tips" className={({ isActive }) => `nav-link ${isActive ? "active" : ""}`} onClick={() => setOpen(false)}>
          Security tips
        </NavLink>
        <NavLink to="/users" end className={({ isActive }) => `nav-link ${isActive || viewingUser ? "active" : ""}`} onClick={() => setOpen(false)}>
          Users
        </NavLink>
        <NavLink to="/users/new" end className={({ isActive }) => `nav-link ${isActive ? "active" : ""}`} onClick={() => setOpen(false)}>
          Add user
        </NavLink>
        <NavLink to="/logs" className={({ isActive }) => `nav-link ${isActive ? "active" : ""}`} onClick={() => setOpen(false)}>
          Activity logs
        </NavLink>
        <NavLink to="/settings" className={({ isActive }) => `nav-link ${isActive ? "active" : ""}`} onClick={() => setOpen(false)}>
          Settings
        </NavLink>
        <div className="spacer" />
        <button className="btn btn-ghost" onClick={() => void logout()}>
          Logout
        </button>
      </aside>
      <div className="main">
        <header className="topbar">
          <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
            <button className="mobile-toggle" onClick={() => setOpen((v) => !v)} aria-label="Menu">
              ☰
            </button>
            <h2>{title}</h2>
          </div>
          <div className="who">
            <img src="/logo.png" alt="" width={28} height={28} />
            <span>
              {user?.full_name}
              <div className="hint">{user?.email}</div>
            </span>
            <button className="btn btn-soft" onClick={() => void logout()}>
              Logout
            </button>
          </div>
        </header>
        <div className="content">
          <Outlet />
        </div>
      </div>
    </div>
  );
}
