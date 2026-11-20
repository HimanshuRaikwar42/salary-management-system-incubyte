import { useEffect, useState } from 'react'
import './App.css'

const API = import.meta.env.VITE_API_URL || 'http://localhost:3000/api/v1'

type Organization = { id: number; name: string; country_code: string; default_currency: string }
type Employee = { id: number; employee_number: string; name: string; email: string; employment_status: string }

function App() {
  const [organizations, setOrganizations] = useState<Organization[]>([])
  const [employees, setEmployees] = useState<Employee[]>([])
  const [selected, setSelected] = useState<number | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [preparedRun, setPreparedRun] = useState<{ id: number; status: string; headcount: number } | null>(null)

  useEffect(() => {
    fetch(`${API}/organizations`)
      .then((response) => response.json())
      .then((data: Organization[]) => {
        setOrganizations(data)
        if (data[0]) setSelected(data[0].id)
      })
      .catch(() => setError('Could not reach the API'))
  }, [])

  async function preparePayroll() {
    if (!selected) return

    const period = new Date().toISOString().slice(0, 7)
    try {
      const response = await fetch(`${API}/payroll_runs`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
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
    if (!selected) return
    fetch(`${API}/employees?organization_id=${selected}&per_page=25`)
      .then((response) => response.json())
      .then((data) => setEmployees(data.data))
      .catch(() => setError('Could not load employees'))
  }, [selected])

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
          <select value={selected ?? ''} onChange={(event) => setSelected(Number(event.target.value))} aria-label="Organization">
            {organizations.map((organization) => <option key={organization.id} value={organization.id}>{organization.name}</option>)}
          </select>
        </header>

        {error && <div className="error" role="alert">{error}</div>}

        <div className="cards">
          <article><span>Employees</span><strong>{employees.length}</strong><small>Current page</small></article>
          <article><span>Payroll runs</span><strong>{preparedRun ? '1' : '—'}</strong><small>{preparedRun ? `${preparedRun.status} · ${preparedRun.headcount} employees` : 'Ready to prepare'}</small></article>
          <article><span>Exceptions</span><strong>—</strong><small>Needs review</small></article>
        </div>

        <article className="table-card">
          <div className="table-heading"><div><p className="eyebrow">Directory</p><h2>Employees</h2></div><button className="primary" onClick={preparePayroll}>Prepare payroll</button></div>
          <div className="table-wrap">
            <table>
              <thead><tr><th>Employee</th><th>Number</th><th>Status</th><th>Email</th></tr></thead>
              <tbody>
                {employees.map((employee) => (
                  <tr key={employee.id}><td>{employee.name}</td><td>{employee.employee_number}</td><td><span className="status">{employee.employment_status}</span></td><td>{employee.email}</td></tr>
                ))}
              </tbody>
            </table>
          </div>
        </article>
      </section>
    </main>
  )
}

export default App
