import { useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { api } from '../lib/api'
import { formatMoney } from '../lib/money'
import { useAuth } from '../lib/auth'
import { StatusPill } from '../components/StatusPill'
import type { AttendanceRecord, Employee, PageMeta, Paginated, PayrollRun } from '../types'

function PayrollTrend({ runs, currency }: { runs: PayrollRun[]; currency: string }) {
  const data = [...runs].sort((a, b) => a.period.localeCompare(b.period)).slice(-6)
  const maximum = Math.max(...data.map((run) => run.net_minor), 1)

  return (
    <figure className="overview-chart">
      <div className="chart-legend"><span><i className="legend-swatch legend-payroll" />Net payroll</span></div>
      {data.length === 0 ? <p className="muted">Payroll totals will appear after the first payroll run.</p> : (
        <svg viewBox="0 0 720 230" role="img" aria-label="Net payroll total by period">
          {[0, 1, 2, 3].map((line) => <line key={line} x1="44" x2="700" y1={28 + line * 48} y2={28 + line * 48} className="chart-gridline" />)}
          {data.map((run, index) => {
            const width = Math.min(54, 600 / data.length - 18)
            const x = 56 + index * (644 / data.length) + (644 / data.length - width) / 2
            const height = run.net_minor > 0 ? Math.max((run.net_minor / maximum) * 142, 3) : 2
            return (
              <g key={run.id}>
                <title>{`${run.period}: ${formatMoney(run.net_minor, currency)}`}</title>
                <rect x={x} y={186 - height} width={width} height={height} rx="6" className="chart-bar chart-bar-payroll" />
                <text x={x + width / 2} y="210" textAnchor="middle" className="chart-label">{run.period.slice(2)}</text>
              </g>
            )
          })}
        </svg>
      )}
    </figure>
  )
}

function AttendanceTrend({ records }: { records: AttendanceRecord[] }) {
  const data = [...records].sort((a, b) => a.period.localeCompare(b.period)).slice(-6)
  const maximum = Math.max(...data.map((record) => Number(record.present_days) + Number(record.lop_days)), 1)

  return (
    <figure className="overview-chart">
      <div className="chart-legend">
        <span><i className="legend-swatch legend-present" />Present</span>
        <span><i className="legend-swatch legend-lop" />Loss of pay</span>
      </div>
      {data.length === 0 ? <p className="muted">Your attendance history will appear here after you submit attendance.</p> : (
        <svg viewBox="0 0 720 230" role="img" aria-label="Attendance days by month">
          {[0, 1, 2, 3].map((line) => <line key={line} x1="44" x2="700" y1={28 + line * 48} y2={28 + line * 48} className="chart-gridline" />)}
          {data.map((record, index) => {
            const width = Math.min(54, 600 / data.length - 18)
            const x = 56 + index * (644 / data.length) + (644 / data.length - width) / 2
            const present = Number(record.present_days)
            const lop = Number(record.lop_days)
            const presentHeight = (present / maximum) * 142
            const lopHeight = (lop / maximum) * 142
            return (
              <g key={record.id}>
                <title>{`${record.period}: ${present} present, ${lop} loss-of-pay, ${record.status}`}</title>
                <rect x={x} y={186 - presentHeight} width={width} height={presentHeight} rx="5" className="chart-bar chart-bar-present" />
                <rect x={x} y={186 - presentHeight - lopHeight} width={width} height={lopHeight} rx="5" className="chart-bar chart-bar-lop" />
                <text x={x + width / 2} y="210" textAnchor="middle" className="chart-label">{record.period.slice(2)}</text>
              </g>
            )
          })}
        </svg>
      )}
    </figure>
  )
}

export function OverviewPage({ organizationId, currency }: { organizationId: number | null; currency: string }) {
  const { token, user } = useAuth()
  const isEmployee = user?.role === 'employee'
  const [runs, setRuns] = useState<PayrollRun[]>([])
  const [employeeMeta, setEmployeeMeta] = useState<PageMeta | null>(null)
  const [attendance, setAttendance] = useState<AttendanceRecord[]>([])
  const [payrollSummary, setPayrollSummary] = useState({ run_count: 0, exception_count: 0, awaiting_approval_count: 0 })
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    let active = true
    async function load() {
      if (!token || !organizationId) {
        setRuns([])
        setAttendance([])
        setEmployeeMeta(null)
        setLoading(false)
        return
      }

      setLoading(true)
      try {
        if (isEmployee) {
          const result = await api<Paginated<AttendanceRecord>>(`/attendance_records?per_page=100`, token)
          if (active) setAttendance(result.data)
        } else {
          const [payrollRuns, employees] = await Promise.all([
            api<Paginated<PayrollRun> & { summary: typeof payrollSummary }>(`/payroll_runs?organization_id=${organizationId}&per_page=6`, token),
            api<{ data: Employee[]; meta: PageMeta }>(`/employees?organization_id=${organizationId}&per_page=1`, token),
          ])
          if (active) {
            setRuns(payrollRuns.data)
            setPayrollSummary(payrollRuns.summary)
            setEmployeeMeta(employees.meta)
          }
        }
        if (active) setError(null)
      } catch (caught) {
        if (active) setError(caught instanceof Error ? caught.message : 'Could not load overview')
      } finally {
        if (active) setLoading(false)
      }
    }
    void load()
    return () => { active = false }
  }, [token, organizationId, isEmployee])

  if (isEmployee) {
    const pending = attendance.filter((record) => record.status === 'pending').length
    const latest = attendance[0]
    return (
      <div className="overview-page">
        {error && <div className="error" role="alert">{error}</div>}
        <div className="overview-welcome">
          <div><p className="eyebrow">Employee self-service</p><h2>Welcome, {user?.employee_name || 'employee'}</h2><p>Keep track of your attendance and monthly payroll details.</p></div>
          <Link className="primary" to="/attendance">Open attendance</Link>
        </div>
        <div className="cards">
          <article><span>Employee number</span><strong className="overview-card-text">{user?.employee_number || '—'}</strong><small>Your payroll identifier</small></article>
          <article><span>Latest attendance</span><strong className="overview-card-text">{latest?.period || '—'}</strong><small>{latest ? <StatusPill value={latest.status} /> : 'No submissions yet'}</small></article>
          <article><span>Awaiting review</span><strong>{pending}</strong><small>Attendance submissions</small></article>
        </div>
        {loading ? <article className="table-card overview-panel"><p>Loading your attendance…</p></article> : (
          <article className="table-card overview-panel">
            <div className="table-heading"><div><p className="eyebrow">Personal trend</p><h2>Attendance by month</h2></div></div>
            <AttendanceTrend records={attendance} />
          </article>
        )}
      </div>
    )
  }

  const latest = runs[0]
  const exceptions = payrollSummary.exception_count
  const awaitingApproval = payrollSummary.awaiting_approval_count

  return (
    <div className="overview-page">
      {error && <div className="error" role="alert">{error}</div>}
      <div className="overview-welcome">
        <div><p className="eyebrow">{user?.role === 'super_admin' ? 'Organization overview' : 'Payroll control tower'}</p><h2>Payroll at a glance</h2><p>Monitor workforce, payroll cycles, and items that need attention.</p></div>
        <Link className="primary" to="/payroll-runs">Manage payroll</Link>
      </div>
      <div className="cards">
        <article><span>Employees</span><strong>{employeeMeta ? employeeMeta.total.toLocaleString() : '—'}</strong><small>In this organization</small></article>
        <article><span>Payroll runs</span><strong>{payrollSummary.run_count}</strong><small>{latest ? `${latest.status} · ${latest.period}` : 'Ready to prepare'}</small></article>
        <article><span>Needs attention</span><strong>{exceptions}</strong><small>{awaitingApproval} payroll cycles in progress</small></article>
      </div>
      <article className="table-card overview-panel">
        <div className="table-heading"><div><p className="eyebrow">Financial trend</p><h2>Net payroll by period</h2></div><Link to="/payroll-runs">All payroll runs</Link></div>
        {loading ? <p className="overview-loading">Loading payroll insights…</p> : <PayrollTrend runs={runs} currency={currency} />}
      </article>
      <article className="table-card">
        <div className="table-heading">
          <div><p className="eyebrow">Recent cycles</p><h2>Latest payroll activity</h2></div>
          <Link className="page-button" to="/payroll-runs">Open payroll runs</Link>
        </div>
        <div className="table-wrap">
          <table>
            <thead><tr><th>Period</th><th>Status</th><th>Headcount</th><th>Exceptions</th><th>Net pay</th></tr></thead>
            <tbody>
              {runs.slice(0, 6).map((run) => (
                <tr key={run.id}>
                  <td><Link to={`/payroll-runs/${run.id}`}>{run.period}</Link></td>
                  <td><StatusPill value={run.status} /></td>
                  <td>{run.headcount}</td>
                  <td>{run.exception_count}</td>
                  <td>{formatMoney(run.net_minor, currency)}</td>
                </tr>
              ))}
              {!loading && runs.length === 0 && <tr><td colSpan={5} className="table-message">No payroll runs yet. Prepare the first cycle from Payroll runs.</td></tr>}
              {loading && <tr><td colSpan={5} className="table-message">Loading payroll activity…</td></tr>}
            </tbody>
          </table>
        </div>
      </article>
    </div>
  )
}
