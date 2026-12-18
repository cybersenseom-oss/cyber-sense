import { BrowserRouter, Navigate, Route, Routes } from "react-router-dom";
import { AuthProvider, RequireAdmin } from "./auth";
import { AppLayout } from "./layout";
import { AddUserPage } from "./pages/AddUserPage";
import { DashboardPage } from "./pages/DashboardPage";
import { LoginPage } from "./pages/LoginPage";
import { LogsPage } from "./pages/LogsPage";
import { NewsPage } from "./pages/NewsPage";
import { ReportsPage } from "./pages/ReportsPage";
import { OtpPage } from "./pages/OtpPage";
import { SettingsPage } from "./pages/SettingsPage";
import { TipsPage } from "./pages/TipsPage";
import { UserDetailPage } from "./pages/UserDetailPage";
import { UsersPage } from "./pages/UsersPage";

export default function App() {
  return (
    <AuthProvider>
      <BrowserRouter>
        <Routes>
          <Route path="/login" element={<LoginPage />} />
          <Route path="/otp" element={<OtpPage />} />
          <Route element={<RequireAdmin />}>
            <Route element={<AppLayout />}>
              <Route path="/" element={<DashboardPage />} />
              <Route path="/reports" element={<ReportsPage />} />
              <Route path="/users" element={<UsersPage />} />
              <Route path="/users/new" element={<AddUserPage />} />
              <Route path="/users/:id" element={<UserDetailPage />} />
              <Route path="/logs" element={<LogsPage />} />
              <Route path="/news" element={<NewsPage />} />
              <Route path="/tips" element={<TipsPage />} />
              <Route path="/settings" element={<SettingsPage />} />
            </Route>
          </Route>
          <Route path="*" element={<Navigate to="/" replace />} />
        </Routes>
      </BrowserRouter>
    </AuthProvider>
  );
}
