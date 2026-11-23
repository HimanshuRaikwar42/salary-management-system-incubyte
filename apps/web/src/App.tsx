import { useEffect, useState } from 'react'
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom'
import { api } from './lib/api'
import { AuthProvider, useAuth } from './lib/auth'
import { AppShell } from './components/AppShell'
import { AttendancePage } from './pages/AttendancePage'
import { AuditEventsPage } from './pages/AuditEventsPage'
import { EmployeesPage } from './pages/EmployeesPage'
import { LoginPage } from './pages/LoginPage'
import { OverviewPage } from './pages/OverviewPage'
import { PaymentsPage } from './pages/PaymentsPage'
import { PayrollRunDetailPage } from './pages/PayrollRunDetailPage'
import { PayrollRunsPage } from './pages/PayrollRunsPage'
import { PayslipsPage } from './pages/PayslipsPage'
import { SalaryStructuresPage } from './pages/SalaryStructuresPage'
import { StatutoryPoliciesPage } from './pages/StatutoryPoliciesPage'
import type { Organization } from './types'
import './App.css'

function AuthenticatedApp() {
  const { token } = useAuth()
  const [organizations, setOrganizations] = useState<Organization[]>([])
  const [selected, setSelected] = useState<number | null>(null)
  const [organizationError, setOrganizationError] = useState<string | null>(null)

  useEffect(() => {
    if (!token) return
    api<Organization[]>('/organizations', token)
      .then((data) => {
        setOrganizations(data)
        setSelected((current) => current ?? data[0]?.id ?? null)
        setOrganizationError(data.length === 0 ? 'This account is not assigned to an organization.' : null)
      })
      .catch((caught) => setOrganizationError(caught instanceof Error ? caught.message : 'Could not load organizations'))
  }, [token])

  const organization = organizations.find((item) => item.id === selected)
  const currency = organization?.default_currency || 'USD'

  return (
    <>
    {organizationError && <div className="error app-error" role="alert">{organizationError}</div>}
    <Routes>
      <Route element={<AppShell organizations={organizations} selected={selected} onSelect={setSelected} />}>
        <Route path="/" element={<OverviewPage organizationId={selected} currency={currency} />} />
        <Route path="/employees" element={<EmployeesPage organizationId={selected} />} />
        <Route path="/salary-structures" element={<SalaryStructuresPage organizationId={selected} currency={currency} />} />
        <Route path="/payroll-runs" element={<PayrollRunsPage organizationId={selected} currency={currency} />} />
        <Route path="/payroll-runs/:id" element={<PayrollRunDetailPage currency={currency} />} />
        <Route path="/payslips" element={<PayslipsPage organizationId={selected} />} />
        <Route path="/payments" element={<PaymentsPage organizationId={selected} />} />
        <Route path="/statutory-policies" element={<StatutoryPoliciesPage organizationId={selected} />} />
        <Route path="/attendance" element={<AttendancePage organizationId={selected} />} />
        <Route path="/audit" element={<AuditEventsPage organizationId={selected} />} />
      </Route>
      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
    </>
  )
}

function Gate() {
  const { token } = useAuth()
  return token ? <AuthenticatedApp /> : <LoginPage />
}

export default function App() {
  return (
    <BrowserRouter>
      <AuthProvider>
        <Gate />
      </AuthProvider>
    </BrowserRouter>
  )
}
