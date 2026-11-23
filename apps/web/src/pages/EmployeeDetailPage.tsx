import { useCallback, useEffect, useState } from 'react'
import { Link, useNavigate, useParams } from 'react-router-dom'
import { StatusPill } from '../components/StatusPill'
import { api } from '../lib/api'
import { formatMoney } from '../lib/money'
import { useAuth } from '../lib/auth'
import type { Employee, Payslip, SalaryStructure } from '../types'

type EmployeeDetail = Employee & {
  organization: { name: string; country_code: string; default_currency: string }
  manager: { name: string; employee_number: string } | null
  user_account: { email: string; role: string; active: boolean } | null
  salary_profile: {
    status: string
    pf_applicable: boolean | null
    pf_number: string | null
    esic_applicable: boolean | null
    esic_number: string | null
    account_name: string | null
    account_number_masked: string | null
    ifsc: string | null
    bank_name: string | null
    branch_name: string | null
  } | null
  salary_structures: SalaryStructure[]
  payroll_history: Array<{ id: number; period: string; run_type: string; run_status: string; item_status: string; gross_minor: number; deductions_minor: number; net_minor: number; currency: string; payslip_id: number | null }>
  payslips: Payslip[]
  attendance_history: Array<{ period: string; present_days: number; lop_days: number; compoff_days: number; source: string }>
}

export function EmployeeDetailPage() {
  const { id } = useParams()
  const navigate = useNavigate()
  const { token, user } = useAuth()
  const [employee, setEmployee] = useState<EmployeeDetail | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)
  const canEdit = user?.role === 'hr' || user?.role === 'admin' || user?.role === 'super_admin'
  const canVerifyProfile = user?.role === 'admin' || user?.role === 'super_admin'

  const load = useCallback(async () => {
    if (!token || !id) return
    setEmployee(await api<EmployeeDetail>(`/employees/${id}`, token))
  }, [token, id])

  useEffect(() => {
    load().catch((caught) => setError(caught instanceof Error ? caught.message : 'Could not load employee'))
  }, [load])

  async function separateEmployee() {
    if (!token || !employee || busy || !window.confirm(`Separate ${employee.name}? Their payroll history will be preserved.`)) return
    setBusy(true)
    try {
      await api(`/employees/${employee.id}`, token, { method: 'DELETE' })
      await load()
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not separate employee')
    } finally {
      setBusy(false)
    }
  }

  async function verifyProfile() {
    if (!token || !employee || busy) return
    setBusy(true)
    try {
      await api(`/employees/${employee.id}/verify_payroll_profile`, token, { method: 'POST' })
      setError(null)
      await load()
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not verify payroll profile')
    } finally {
      setBusy(false)
    }
  }

  if (!employee) return error ? <div className="error" role="alert">{error}</div> : <p>Loading employee…</p>

  return (
    <>
      {error && <div className="error" role="alert">{error}</div>}
      <article className="table-card">
        <div className="table-heading">
          <div><p className="eyebrow">{employee.organization.name} · {employee.employee_number}</p><h2>{employee.name}</h2><p className="muted">{employee.designation || 'Employee'}{employee.department ? ` · ${employee.department}` : ''}</p></div>
          <div className="directory-actions"><StatusPill value={employee.employment_status} />{canEdit && <Link className="page-button" to={`/employees/${employee.id}/edit`}>Edit details</Link>}{canEdit && employee.employment_status !== 'separated' && <button className="page-button" type="button" disabled={busy} onClick={() => void separateEmployee()}>Separate employee</button>}</div>
        </div>
        <div className="form-grid">
          <p><strong>Work email</strong><br />{employee.email}</p><p><strong>Phone</strong><br />{employee.phone || '—'}</p>
          <p><strong>Country / currency</strong><br />{employee.country_code} · {employee.organization.default_currency}</p><p><strong>Employment type</strong><br />{employee.employment_type || '—'}</p>
          <p><strong>Joining date</strong><br />{employee.joining_date || '—'}</p><p><strong>Confirmation date</strong><br />{employee.confirmation_date || '—'}</p>
          <p><strong>Manager</strong><br />{employee.manager ? `${employee.manager.name} (${employee.manager.employee_number})` : '—'}</p><p><strong>Work location</strong><br />{employee.work_location || '—'}</p>
          <p><strong>Address</strong><br />{[employee.address_line1, employee.address_line2, employee.city, employee.state, employee.postal_code].filter(Boolean).join(', ') || '—'}</p>
          <p><strong>Login account</strong><br />{employee.user_account ? `${employee.user_account.email} · ${employee.user_account.role} · ${employee.user_account.active ? 'active' : 'inactive'}` : 'No login account'}</p>
        </div>
      </article>
      <article className="table-card">
        <div className="table-heading"><div><p className="eyebrow">Compensation profile</p><h2>Payroll and bank details</h2></div></div>
        {employee.salary_profile ? <><div className="form-grid">
          <p><strong>Profile status</strong><br />{employee.salary_profile.status}</p><p><strong>PF eligibility / ID</strong><br />{employee.salary_profile.pf_applicable ? 'Applicable' : 'Not applicable'} · {employee.salary_profile.pf_number || '—'}</p>
          <p><strong>ESIC eligibility / ID</strong><br />{employee.salary_profile.esic_applicable ? 'Applicable' : 'Not applicable'} · {employee.salary_profile.esic_number || '—'}</p><p><strong>Salary account</strong><br />{employee.salary_profile.account_name || '—'} · {employee.salary_profile.account_number_masked || '—'}</p>
          <p><strong>Bank / branch</strong><br />{[employee.salary_profile.bank_name, employee.salary_profile.branch_name].filter(Boolean).join(' · ') || '—'}</p><p><strong>Routing code</strong><br />{employee.salary_profile.ifsc || '—'}</p>
        </div>{canVerifyProfile && employee.salary_profile.status !== 'verified' && <button className="primary" type="button" disabled={busy} onClick={() => void verifyProfile()}>Verify bank details</button>}</> : <p className="muted">No salary profile is recorded.</p>}
      </article>
      <article className="table-card">
        <div className="table-heading"><div><p className="eyebrow">Effective-dated history</p><h2>Salary structures</h2></div><Link to="/salary-structures">Manage structures</Link></div>
        <div className="table-wrap"><table><thead><tr><th>Effective</th><th>Status</th><th>Monthly CTC</th><th>Basic / HRA (monthly)</th><th></th></tr></thead><tbody>
          {employee.salary_structures.map((structure) => <tr key={structure.id}><td>{structure.effective_from} – {structure.effective_to || 'Current'}</td><td><StatusPill value={structure.status} /></td><td>{formatMoney(structure.ctc_minor, structure.currency)}</td><td>{formatMoney(structure.basic_minor, structure.currency)} / {formatMoney(structure.hra_minor, structure.currency)}</td><td><Link to={`/salary-structures/${structure.id}`}>Details</Link></td></tr>)}
          {employee.salary_structures.length === 0 && <tr><td colSpan={5} className="table-message">No salary structures recorded.</td></tr>}
        </tbody></table></div>
      </article>
      <article className="table-card">
        <div className="table-heading"><div><p className="eyebrow">Locked payroll snapshots</p><h2>Payroll history</h2></div><Link to="/payroll-runs">Payroll runs</Link></div>
        <div className="table-wrap"><table><thead><tr><th>Period</th><th>Run / item status</th><th>Gross</th><th>Deductions</th><th>Net pay</th><th></th></tr></thead><tbody>
          {employee.payroll_history.map((item) => <tr key={item.id}><td>{item.period}</td><td>{item.run_type} · {item.run_status} / {item.item_status}</td><td>{formatMoney(item.gross_minor, item.currency)}</td><td>{formatMoney(item.deductions_minor, item.currency)}</td><td>{formatMoney(item.net_minor, item.currency)}</td><td>{item.payslip_id && <Link to={`/payslips/${item.payslip_id}`}>Payslip</Link>}</td></tr>)}
          {employee.payroll_history.length === 0 && <tr><td colSpan={6} className="table-message">No payroll history recorded.</td></tr>}
        </tbody></table></div>
      </article>
      <article className="table-card">
        <div className="table-heading"><div><p className="eyebrow">Attendance records</p><h2>Recent attendance</h2></div></div>
        <div className="table-wrap"><table><thead><tr><th>Period</th><th>Present days</th><th>LOP days</th><th>Comp-off</th><th>Source</th></tr></thead><tbody>
          {employee.attendance_history.map((record) => <tr key={`${record.period}-${record.source}`}><td>{record.period}</td><td>{record.present_days}</td><td>{record.lop_days}</td><td>{record.compoff_days}</td><td>{record.source}</td></tr>)}
          {employee.attendance_history.length === 0 && <tr><td colSpan={5} className="table-message">No attendance records recorded.</td></tr>}
        </tbody></table></div>
      </article>
      <div className="pagination-controls"><button className="page-button" type="button" onClick={() => navigate('/employees')}>Back to employees</button></div>
    </>
  )
}
