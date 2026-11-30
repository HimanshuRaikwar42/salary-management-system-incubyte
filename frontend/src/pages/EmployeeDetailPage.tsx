import { useCallback, useEffect, useState } from 'react'
import { Link, useNavigate, useParams } from 'react-router-dom'
import { StatusPill } from '../components/StatusPill'
import { DetailField, DetailHero, DetailPage, DetailSection } from '../components/DetailLayout'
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
    <DetailPage>
      {error && <div className="error" role="alert">{error}</div>}
      <DetailHero
        eyebrow={`${employee.organization.name} · Employee profile`}
        title={employee.name}
        subtitle={<>{employee.employee_number} · {employee.designation || 'Employee'}{employee.department ? ` · ${employee.department}` : ''}</>}
        status={<StatusPill value={employee.employment_status} />}
        actions={<>{canEdit && <Link className="page-button" to={`/employees/${employee.id}/edit`}>Edit details</Link>}{canEdit && employee.employment_status !== 'separated' && <button className="page-button" type="button" disabled={busy} onClick={() => void separateEmployee()}>Separate employee</button>}</>}
      />
      <DetailSection eyebrow="Personal and employment" title="Employee information">
        <div className="detail-grid">
          <DetailField label="Work email">{employee.email}</DetailField>
          <DetailField label="Phone">{employee.phone}</DetailField>
          <DetailField label="Country / currency">{employee.country_code} · {employee.organization.default_currency}</DetailField>
          <DetailField label="Employment type">{employee.employment_type}</DetailField>
          <DetailField label="Joining date">{employee.joining_date}</DetailField>
          <DetailField label="Confirmation date">{employee.confirmation_date}</DetailField>
          <DetailField label="Manager">{employee.manager ? `${employee.manager.name} (${employee.manager.employee_number})` : '—'}</DetailField>
          <DetailField label="Work location">{employee.work_location}</DetailField>
          <DetailField label="Address">{[employee.address_line1, employee.address_line2, employee.city, employee.state, employee.postal_code].filter(Boolean).join(', ')}</DetailField>
          <DetailField label="Login account">{employee.user_account ? `${employee.user_account.email} · ${employee.user_account.role} · ${employee.user_account.active ? 'active' : 'inactive'}` : 'No login account'}</DetailField>
        </div>
      </DetailSection>
      <DetailSection eyebrow="Compensation profile" title="Payroll and bank details" actions={canVerifyProfile && employee.salary_profile?.status !== 'verified' ? <button className="primary" type="button" disabled={busy || !employee.salary_profile} onClick={() => void verifyProfile()}>Verify bank details</button> : undefined}>
        {employee.salary_profile ? <div className="detail-grid">
          <DetailField label="Profile status">{employee.salary_profile.status}</DetailField>
          <DetailField label="PF eligibility / ID">{employee.salary_profile.pf_applicable ? 'Applicable' : 'Not applicable'} · {employee.salary_profile.pf_number}</DetailField>
          <DetailField label="ESIC eligibility / ID">{employee.salary_profile.esic_applicable ? 'Applicable' : 'Not applicable'} · {employee.salary_profile.esic_number}</DetailField>
          <DetailField label="Salary account">{employee.salary_profile.account_name} · {employee.salary_profile.account_number_masked}</DetailField>
          <DetailField label="Bank / branch">{[employee.salary_profile.bank_name, employee.salary_profile.branch_name].filter(Boolean).join(' · ')}</DetailField>
          <DetailField label="Routing code">{employee.salary_profile.ifsc}</DetailField>
        </div> : <p className="muted">No salary profile is recorded.</p>}
      </DetailSection>
      <DetailSection eyebrow="Effective-dated history" title="Salary structures" actions={<Link to="/salary-structures">Manage structures</Link>}>
        <div className="table-wrap"><table><thead><tr><th>Effective</th><th>Status</th><th>Monthly CTC</th><th>Basic / HRA (monthly)</th><th></th></tr></thead><tbody>
          {employee.salary_structures.map((structure) => <tr key={structure.id}><td>{structure.effective_from} – {structure.effective_to || 'Current'}</td><td><StatusPill value={structure.status} /></td><td>{formatMoney(structure.ctc_minor, structure.currency)}</td><td>{formatMoney(structure.basic_minor, structure.currency)} / {formatMoney(structure.hra_minor, structure.currency)}</td><td><Link to={`/salary-structures/${structure.id}`}>Details</Link></td></tr>)}
          {employee.salary_structures.length === 0 && <tr><td colSpan={5} className="table-message">No salary structures recorded.</td></tr>}
        </tbody></table></div>
      </DetailSection>
      <DetailSection eyebrow="Locked payroll snapshots" title="Payroll history" actions={<Link to="/payroll-runs">Payroll runs</Link>}>
        <div className="table-wrap"><table><thead><tr><th>Period</th><th>Run / item status</th><th>Gross</th><th>Deductions</th><th>Net pay</th><th></th></tr></thead><tbody>
          {employee.payroll_history.map((item) => <tr key={item.id}><td>{item.period}</td><td>{item.run_type} · {item.run_status} / {item.item_status}</td><td>{formatMoney(item.gross_minor, item.currency)}</td><td>{formatMoney(item.deductions_minor, item.currency)}</td><td>{formatMoney(item.net_minor, item.currency)}</td><td>{item.payslip_id && <Link to={`/payslips/${item.payslip_id}`}>Payslip</Link>}</td></tr>)}
          {employee.payroll_history.length === 0 && <tr><td colSpan={6} className="table-message">No payroll history recorded.</td></tr>}
        </tbody></table></div>
      </DetailSection>
      <DetailSection eyebrow="Attendance records" title="Recent attendance">
        <div className="table-wrap"><table><thead><tr><th>Period</th><th>Present days</th><th>LOP days</th><th>Comp-off</th><th>Source</th></tr></thead><tbody>
          {employee.attendance_history.map((record) => <tr key={`${record.period}-${record.source}`}><td>{record.period}</td><td>{record.present_days}</td><td>{record.lop_days}</td><td>{record.compoff_days}</td><td>{record.source}</td></tr>)}
          {employee.attendance_history.length === 0 && <tr><td colSpan={5} className="table-message">No attendance records recorded.</td></tr>}
        </tbody></table></div>
      </DetailSection>
      <div className="detail-toolbar"><button className="page-button" type="button" onClick={() => navigate('/employees')}>Back to employees</button></div>
    </DetailPage>
  )
}
