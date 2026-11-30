import { useCallback, useEffect, useState } from 'react'
import { BrowserRouter, Navigate, Route, Routes, useLocation } from 'react-router-dom'
import { api } from './lib/api'
import { AuthProvider, useAuth } from './lib/auth'
import { AppShell } from './components/AppShell'
import { AttendancePage } from './pages/AttendancePage'
import { AuditEventsPage } from './pages/AuditEventsPage'
import { EmployeesPage } from './pages/EmployeesPage'
import { EmployeeDetailPage } from './pages/EmployeeDetailPage'
import { EmployeeFormPage } from './pages/EmployeeFormPage'
import { LoginPage } from './pages/LoginPage'
import { OrganizationsPage } from './pages/OrganizationsPage'
import { OverviewPage } from './pages/OverviewPage'
import { PaymentsPage } from './pages/PaymentsPage'
import { PayrollRunDetailPage } from './pages/PayrollRunDetailPage'
import { PayrollRunsPage } from './pages/PayrollRunsPage'
import { PayslipsPage } from './pages/PayslipsPage'
import { PayslipDetailPage } from './pages/PayslipDetailPage'
import { SalaryStructuresPage } from './pages/SalaryStructuresPage'
import { SalaryStructureDetailPage } from './pages/SalaryStructureDetailPage'
import { StatutoryPoliciesPage } from './pages/StatutoryPoliciesPage'
import { UsersPage } from './pages/UsersPage'
import type { Organization, Paginated } from './types'
import './App.css'

function AuthenticatedApp() {
  const { token, user } = useAuth()
  const location = useLocation()
  const [organizations, setOrganizations] = useState<Organization[]>([])
  const [selected, setSelected] = useState<number | null>(null)
  const [organizationError, setOrganizationError] = useState<string | null>(null)

  const loadOrganizations = useCallback(async (preferredId?: number) => {
    if (!token) return
    const result = await api<Paginated<Organization>>('/organizations?per_page=100', token)
    setOrganizations(result.data)
    setSelected((current) => preferredId ?? (current && result.data.some((organization) => organization.id === current) ? current : result.data[0]?.id ?? null))
    setOrganizationError(result.data.length === 0 ? 'This account is not assigned to an organization.' : null)
  }, [token])

  useEffect(() => {
    loadOrganizations().catch((caught) => setOrganizationError(caught instanceof Error ? caught.message : 'Could not load organizations'))
  }, [loadOrganizations])

  const organization = organizations.find((item) => item.id === selected)
  const currency = organization?.default_currency || 'USD'

  if (user?.role === 'employee' && !['/attendance', '/'].includes(location.pathname)) {
    return <Navigate to="/attendance" replace />
  }

  return (
    <>
    {organizationError && <div className="error app-error" role="alert">{organizationError}</div>}
    <Routes>
      <Route element={<AppShell organizations={organizations} selected={selected} onSelect={setSelected} organizationName={organization?.name} />}>
        <Route path="/" element={<OverviewPage organizationId={selected} currency={currency} />} />
        <Route path="/employees" element={<EmployeesPage organizationId={selected} />} />
        <Route path="/employees/new" element={<EmployeeFormPage organizationId={selected} organizationCountry={organization?.country_code || ''} />} />
        <Route path="/employees/:id" element={<EmployeeDetailPage />} />
        <Route path="/employees/:id/edit" element={<EmployeeFormPage organizationId={selected} organizationCountry={organization?.country_code || ''} />} />
        <Route path="/users" element={<UsersPage organizationId={selected} />} />
        <Route path="/organizations" element={<OrganizationsPage onCreated={(id) => void loadOrganizations(id)} />} />
        <Route path="/salary-structures" element={<SalaryStructuresPage organizationId={selected} currency={currency} />} />
        <Route path="/salary-structures/:id" element={<SalaryStructureDetailPage currency={currency} />} />
        <Route path="/payroll-runs" element={<PayrollRunsPage organizationId={selected} currency={currency} />} />
        <Route path="/payroll-runs/:id" element={<PayrollRunDetailPage currency={currency} />} />
        <Route path="/payslips" element={<PayslipsPage organizationId={selected} />} />
        <Route path="/payslips/:id" element={<PayslipDetailPage />} />
        <Route path="/payments" element={<PaymentsPage organizationId={selected} />} />
        <Route path="/statutory-policies" element={<StatutoryPoliciesPage organizationId={selected} organizationCountry={organization?.country_code || ''} />} />
        <Route path="/attendance" element={<AttendancePage organizationId={selected} organizationName={organization?.name} />} />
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
