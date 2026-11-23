import { useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { api } from '../lib/api'
import { formatMoney } from '../lib/money'
import { useAuth } from '../lib/auth'
import { StatusPill } from '../components/StatusPill'
import type { Employee, PageMeta, PayrollRun } from '../types'

export function OverviewPage({ organizationId, currency }: { organizationId: number | null; currency: string }) {
  const { token } = useAuth()
  const [runs, setRuns] = useState<PayrollRun[]>([])
  const [employeeMeta, setEmployeeMeta] = useState<PageMeta | null>(null)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    if (!token || !organizationId) return
    Promise.all([
      api<PayrollRun[]>(`/payroll_runs?organization_id=${organizationId}`, token),
      api<{ data: Employee[]; meta: PageMeta }>(`/employees?organization_id=${organizationId}&per_page=1`, token),
    ]).then(([payrollRuns, employees]) => {
      setRuns(payrollRuns)
      setEmployeeMeta(employees.meta)
      setError(null)
    }).catch((caught) => setError(caught instanceof Error ? caught.message : 'Could not load overview'))
  }, [token, organizationId])

  const latest = runs[0]
  const exceptions = runs.reduce((sum, run) => sum + (run.exception_count || 0), 0)

  return (
    <>
      {error && <div className="error" role="alert">{error}</div>}
      <div className="cards">
        <article><span>Employees</span><strong>{employeeMeta ? employeeMeta.total.toLocaleString() : '—'}</strong><small>In this organization</small></article>
        <article><span>Payroll runs</span><strong>{runs.length}</strong><small>{latest ? `${latest.status} · ${latest.period}` : 'Ready to prepare'}</small></article>
        <article><span>Exceptions</span><strong>{exceptions || '—'}</strong><small>Needs review</small></article>
      </div>
      <article className="table-card">
        <div className="table-heading">
          <div><p className="eyebrow">Control tower</p><h2>Latest payroll activity</h2></div>
          <Link className="primary" to="/payroll-runs">Open payroll runs</Link>
        </div>
        <div className="table-wrap">
          <table>
            <thead><tr><th>Period</th><th>Status</th><th>Headcount</th><th>Net pay</th></tr></thead>
            <tbody>
              {runs.slice(0, 6).map((run) => (
                <tr key={run.id}>
                  <td><Link to={`/payroll-runs/${run.id}`}>{run.period}</Link></td>
                  <td><StatusPill value={run.status} /></td>
                  <td>{run.headcount}</td>
                  <td>{formatMoney(run.net_minor, currency)}</td>
                </tr>
              ))}
              {runs.length === 0 && <tr><td colSpan={4} className="table-message">No payroll runs yet. Prepare the first cycle from Payroll runs.</td></tr>}
            </tbody>
          </table>
        </div>
      </article>
    </>
  )
}
