import { useEffect, useState } from 'react'
import { Link, useParams } from 'react-router-dom'
import { StatusPill } from '../components/StatusPill'
import { api, download } from '../lib/api'
import { formatMoney } from '../lib/money'
import { useAuth } from '../lib/auth'
import type { PayslipDetail } from '../types'

const componentRows = [
  ['Basic salary', 'basic_minor'],
  ['Housing allowance', 'hra_minor'],
  ['Employee provident fund', 'employee_pf_minor'],
  ['Employee ESIC', 'employee_esic_minor'],
  ['Professional tax', 'pt_minor'],
  ['TDS', 'tds_minor'],
  ['Employer provident fund', 'employer_pf_minor'],
  ['Employer ESIC', 'employer_esic_minor'],
] as const

export function PayslipDetailPage() {
  const { id } = useParams()
  const { token } = useAuth()
  const [payslip, setPayslip] = useState<PayslipDetail | null>(null)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    if (!token || !id) return
    api<PayslipDetail>(`/payslips/${id}`, token)
      .then(setPayslip)
      .catch((caught) => setError(caught instanceof Error ? caught.message : 'Could not load payslip'))
  }, [token, id])

  async function downloadPdf() {
    if (!token || !payslip) return
    try {
      await download(`/payslips/${payslip.id}/pdf`, token, `payslip-${payslip.employee_number}-${payslip.period}.pdf`)
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not download payslip')
    }
  }

  if (!payslip) return error ? <div className="error" role="alert">{error}</div> : <p>Loading payslip…</p>
  const currency = payslip.currency

  return (
    <>
      {error && <div className="error" role="alert">{error}</div>}
      <article className="table-card">
        <div className="table-heading"><div><p className="eyebrow">{payslip.organization.name} · {payslip.organization.legal_name || ''}</p><h2>Payslip · {payslip.period}</h2><p className="muted">{payslip.organization.address_line1} {payslip.organization.city} {payslip.organization.postal_code}</p></div><button className="primary" type="button" onClick={() => void downloadPdf()}>Download PDF</button></div>
        <div className="form-grid">
          <p><strong>Employee</strong><br /><Link to={`/employees/${payslip.employee_id}`}>{payslip.employee.first_name} {payslip.employee.last_name}</Link> · {payslip.employee_number}</p>
          <p><strong>Country / department</strong><br />{payslip.employee.country_code} · {payslip.employee.department || '—'}</p>
          <p><strong>Work email / phone</strong><br />{payslip.employee.email || '—'} · {payslip.employee.phone || '—'}</p>
          <p><strong>Payroll run</strong><br /><Link to={`/payroll-runs/${payslip.payroll_run.id}`}>#{payslip.payroll_run.id} · {payslip.payroll_run.run_type}</Link> <StatusPill value={payslip.payroll_run.status} /></p>
          <p><strong>Attendance</strong><br />Payable {payslip.payroll_run.payable_days}/{payslip.payroll_run.period_days} · LOP {payslip.payroll_run.lop_days} · Comp-off {payslip.payroll_run.compoff_days}</p>
          <p><strong>Tax / bank routing</strong><br />PF {payslip.employee.salary_profile?.pf_number || '—'} · ESIC {payslip.employee.salary_profile?.esic_number || '—'} · IFSC {payslip.employee.salary_profile?.ifsc || '—'}</p>
        </div>
      </article>
      <article className="table-card">
        <div className="table-heading"><div><p className="eyebrow">Locked calculation snapshot</p><h2>Earnings and deductions</h2></div></div>
        <div className="table-wrap"><table><thead><tr><th>Component</th><th>Amount</th><th>Category</th></tr></thead><tbody>
          {componentRows.map(([label, key]) => <tr key={key}><td>{label}</td><td>{formatMoney(Number(payslip.calculation_trace[key] || 0), currency)}</td><td>{key.startsWith('employer_') ? 'Employer cost' : key.includes('basic') || key.includes('hra') ? 'Earning' : 'Employee deduction'}</td></tr>)}
          <tr><th>Gross pay</th><th>{formatMoney(payslip.gross_minor, currency)}</th><td>Earnings total</td></tr>
          <tr><th>Total deductions</th><th>{formatMoney(payslip.deductions_minor, currency)}</th><td>Employee deductions</td></tr>
          <tr><th>Net pay</th><th>{formatMoney(payslip.net_minor, currency)}</th><td>Take-home pay</td></tr>
          <tr><th>Employer cost</th><th>{formatMoney(payslip.payroll_run.employer_cost_minor, currency)}</th><td>Employer total</td></tr>
        </tbody></table></div>
        <div className="pagination"><span>Statutory policy: {String(payslip.calculation_trace.statutory_policy_name || payslip.calculation_trace.statutory_policy_id || 'Not recorded')} · Employee country: {payslip.employee.country_code}</span><span>Snapshot checksum: {payslip.checksum || 'PDF generated on download'}</span></div>
      </article>
    </>
  )
}
