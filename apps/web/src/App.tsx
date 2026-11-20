import { useEffect, useState } from 'react'
import './App.css'

const API = import.meta.env.VITE_API_URL || 'http://localhost:3000/api/v1'

type Organization = { id: number; name: string; country_code: string; default_currency: string }
type Employee = { id: number; employee_number: string; name: string; email: string; employment_status: string }
type EmployeeMeta = { page: number; per_page: number; total: number; total_pages: number }
type EmployeeResponse = { data: Employee[]; meta: EmployeeMeta }

function App() {
  const [organizations, setOrganizations] = useState<Organization[]>([])
  const [employees, setEmployees] = useState<Employee[]>([])
  const [employeeMeta, setEmployeeMeta] = useState<EmployeeMeta>({ page: 1, per_page: 25, total: 0, total_pages: 0 })
  const [selected, setSelected] = useState<number | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [employeeLoading, setEmployeeLoading] = useState(false)
  const [page, setPage] = useState(1)
  const [perPage, setPerPage] = useState(25)
  const [searchInput, setSearchInput] = useState('')
  const [search, setSearch] = useState('')
  const [preparedRun, setPreparedRun] = useState<{ id: number; status: string; headcount: number } | null>(null)
  const [token, setToken] = useState<string | null>(() => localStorage.getItem('payroll_token'))
  const [sessionUser, setSessionUser] = useState<{ email: string; role: string } | null>(null)
  const [email, setEmail] = useState('hr@example.com')
  const [password, setPassword] = useState('Password123!')
  const [loggingIn, setLoggingIn] = useState(false)

  useEffect(() => {
    const timer = window.setTimeout(() => {
      setSearch(searchInput.trim())
      setPage(1)
    }, 250)

    return () => window.clearTimeout(timer)
  }, [searchInput])

  async function login() {
    setLoggingIn(true)
    setError(null)
    try {
      const response = await fetch(`${API}/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email, password }),
      })
      const data = await response.json()
      if (!response.ok) throw new Error(data.error?.message || 'Login failed')
      localStorage.setItem('payroll_token', data.token)
      setToken(data.token)
      setSessionUser(data.user)
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Login failed')
    } finally {
      setLoggingIn(false)
    }
  }

  async function logout() {
    if (token) {
      await fetch(`${API}/logout`, { method: 'DELETE', headers: { Authorization: `Bearer ${token}` } }).catch(() => undefined)
    }
    localStorage.removeItem('payroll_token')
    setToken(null)
    setSessionUser(null)
  }

  useEffect(() => {
    if (!token) return
    fetch(`${API}/me`, { headers: { Authorization: `Bearer ${token}` } })
      .then((response) => response.ok ? response.json() : Promise.reject())
      .then((data: { user: { email: string; role: string } }) => setSessionUser(data.user))
      .catch(() => {
        localStorage.removeItem('payroll_token')
        setToken(null)
      })
  }, [token])

  useEffect(() => {
    if (!token) return
    fetch(`${API}/organizations`, { headers: { Authorization: `Bearer ${token}` } })
      .then((response) => response.json())
      .then((data: Organization[]) => {
        setOrganizations(data)
        if (data[0]) setSelected(data[0].id)
      })
      .catch(() => setError('Could not reach the API'))
  }, [token])

  async function preparePayroll() {
    if (!selected) return

    const period = new Date().toISOString().slice(0, 7)
    try {
      const response = await fetch(`${API}/payroll_runs`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
        body: JSON.stringify({ organization_id: selected, period, run_type: 'regular' }),
      })
      const data = await response.json()
      if (!response.ok) throw new Error(data.error?.message || 'Could not prepare payroll')
      setPreparedRun({ id: data.id, status: data.status, headcount: data.headcount })
      setError(null)
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not prepare payroll')
    }
  }

  useEffect(() => {
    if (!selected || !token) return

    const controller = new AbortController()
    const loadEmployees = async () => {
      setEmployeeLoading(true)
      setEmployees([])
      setError(null)

      const query = new URLSearchParams({
        organization_id: String(selected),
        page: String(page),
        per_page: String(perPage),
      })
      if (search) query.set('search', search)

      try {
        const response = await fetch(`${API}/employees?${query}`, {
          headers: { Authorization: `Bearer ${token}` },
          signal: controller.signal,
        })
        const body = await response.json()
        if (!response.ok) throw new Error(body.error?.message || 'Could not load employees')
        const result = body as EmployeeResponse
        setEmployees(result.data)
        setEmployeeMeta(result.meta)
      } catch (caught) {
        if (controller.signal.aborted) return
        setError(caught instanceof Error ? caught.message : 'Could not load employees')
      } finally {
        if (!controller.signal.aborted) setEmployeeLoading(false)
      }
    }

    void loadEmployees()
    return () => controller.abort()
  }, [selected, token, page, perPage, search])

  if (!token) {
    return (
      <main className="login-shell">
        <form className="login-card" onSubmit={(event) => { event.preventDefault(); void login() }}>
          <div className="brand login-brand"><span>PP</span><strong>Payroll Platform</strong></div>
          <p className="eyebrow">Secure sign in</p>
          <h1>Welcome back</h1>
          {error && <div className="error" role="alert">{error}</div>}
          <label>Email<input type="email" value={email} onChange={(event) => setEmail(event.target.value)} required /></label>
          <label>Password<input type="password" value={password} onChange={(event) => setPassword(event.target.value)} required /></label>
          <button className="primary login-button" type="submit" disabled={loggingIn}>{loggingIn ? 'Signing in…' : 'Sign in'}</button>
          <small>Demo accounts: superadmin, admin, or hr@example.com</small>
        </form>
      </main>
    )
  }

  return (
    <main className="app-shell">
      <aside>
        <div className="brand"><span>PP</span><strong>Payroll Platform</strong></div>
        <nav aria-label="Main navigation">
          <button className="nav-active">Overview</button>
          <button>Employees</button>
          <button>Salary structures</button>
          <button>Payroll runs</button>
          <button>Reports</button>
        </nav>
      </aside>

      <section className="content">
        <header>
          <div>
            <p className="eyebrow">HR workspace</p>
            <h1>Payroll overview</h1>
          </div>
          <div className="account-controls">
            {sessionUser && <span className="account-role">{sessionUser.role.replace('_', ' ')}</span>}
            <button className="logout-button" type="button" onClick={() => void logout()}>Sign out</button>
          </div>
          <select value={selected ?? ''} onChange={(event) => { setSelected(Number(event.target.value)); setPage(1) }} aria-label="Organization">
            {organizations.map((organization) => <option key={organization.id} value={organization.id}>{organization.name}</option>)}
          </select>
        </header>

        {error && <div className="error" role="alert">{error}</div>}

        <div className="cards">
          <article><span>Employees</span><strong>{employeeMeta.total.toLocaleString()}</strong><small>In this organization</small></article>
          <article><span>Payroll runs</span><strong>{preparedRun ? '1' : '—'}</strong><small>{preparedRun ? `${preparedRun.status} · ${preparedRun.headcount} employees` : 'Ready to prepare'}</small></article>
          <article><span>Exceptions</span><strong>—</strong><small>Needs review</small></article>
        </div>

        <article className="table-card">
          <div className="table-heading">
            <div><p className="eyebrow">Directory</p><h2>Employees</h2></div>
            <div className="directory-actions">
              <label className="search-label">
                <span className="sr-only">Search employees</span>
                <input value={searchInput} onChange={(event) => setSearchInput(event.target.value)} placeholder="Search employees" type="search" />
              </label>
              {sessionUser && <button className="primary" onClick={preparePayroll}>Prepare payroll</button>}
            </div>
          </div>
          <div className="table-wrap">
            <table>
              <thead><tr><th>Employee</th><th>Number</th><th>Status</th><th>Email</th></tr></thead>
              <tbody>
                {employeeLoading && <tr><td colSpan={4} className="table-message">Loading employees…</td></tr>}
                {!employeeLoading && employees.length === 0 && <tr><td colSpan={4} className="table-message">No employees found.</td></tr>}
                {employees.map((employee) => (
                  <tr key={employee.id}><td>{employee.name}</td><td>{employee.employee_number}</td><td><span className="status">{employee.employment_status}</span></td><td>{employee.email}</td></tr>
                ))}
              </tbody>
            </table>
          </div>
          <div className="pagination">
            <div className="pagination-summary">
              Showing {employeeMeta.total === 0 ? 0 : (employeeMeta.page - 1) * employeeMeta.per_page + 1}–{Math.min(employeeMeta.page * employeeMeta.per_page, employeeMeta.total)} of {employeeMeta.total.toLocaleString()}
            </div>
            <div className="pagination-controls">
              <label className="page-size">
                Rows
                <select value={perPage} onChange={(event) => { setPerPage(Number(event.target.value)); setPage(1) }}>
                  {[10, 25, 50, 100].map((size) => <option key={size} value={size}>{size}</option>)}
                </select>
              </label>
              <button type="button" className="page-button" onClick={() => setPage(1)} disabled={page <= 1 || employeeLoading} aria-label="First page">«</button>
              <button type="button" className="page-button" onClick={() => setPage((current) => Math.max(1, current - 1))} disabled={page <= 1 || employeeLoading}>Previous</button>
              <span className="page-count">Page {employeeMeta.total_pages === 0 ? 0 : page} of {employeeMeta.total_pages}</span>
              <button type="button" className="page-button" onClick={() => setPage((current) => Math.min(employeeMeta.total_pages, current + 1))} disabled={page >= employeeMeta.total_pages || employeeLoading}>Next</button>
              <button type="button" className="page-button" onClick={() => setPage(employeeMeta.total_pages)} disabled={page >= employeeMeta.total_pages || employeeLoading} aria-label="Last page">»</button>
            </div>
          </div>
        </article>
      </section>
    </main>
  )
}

export default App
