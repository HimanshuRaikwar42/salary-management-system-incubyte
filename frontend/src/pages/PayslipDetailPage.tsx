import { useEffect, useState } from 'react'
import { Link, useParams } from 'react-router-dom'
import { StatusPill } from '../components/StatusPill'
import { api, download } from '../lib/api'
import { formatMoney } from '../lib/money'
import { useAuth } from '../lib/auth'
import type { PayslipDetail } from '../types'
import { DetailField, DetailHero, DetailMetric, DetailMetrics, DetailPage, DetailSection } from '../components/DetailLayout'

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
    <DetailPage>
      {error && <div className="error" role="alert">{error}</div>}
      <DetailHero
        eyebrow={`${payslip.organization.name} · ${payslip.organization.legal_name || 'Payslip'}`}
        title={`Payslip · ${payslip.period}`}
        subtitle={`${payslip.organization.address_line1 || ''} ${payslip.organization.city || ''} ${payslip.organization.postal_code || ''}`.trim()}
        status={<StatusPill value={payslip.payroll_run.status} />}
        actions={<button className="primary" type="button" onClick={() => void downloadPdf()}>Download PDF</button>}
      />
      <DetailSection eyebrow="Recipient and period" title="Employee and attendance">
        <div className="detail-grid">
          <DetailField label="Employee"><Link to={`/employees/${payslip.employee_id}`}>{payslip.employee.first_name} {payslip.employee.last_name}</Link> · {payslip.employee_number}</DetailField>
          <DetailField label="Country / department">{payslip.employee.country_code} · {payslip.employee.department}</DetailField>
          <DetailField label="Work email / phone">{payslip.employee.email} · {payslip.employee.phone}</DetailField>
          <DetailField label="Payroll run"><Link to={`/payroll-runs/${payslip.payroll_run.id}`}>#{payslip.payroll_run.id} · {payslip.payroll_run.run_type}</Link></DetailField>
          <DetailField label="Payable days">{payslip.payroll_run.payable_days} / {payslip.payroll_run.period_days}</DetailField>
          <DetailField label="LOP / comp-off">{payslip.payroll_run.lop_days} / {payslip.payroll_run.compoff_days}</DetailField>
          <DetailField label="Tax / bank routing">PF {payslip.employee.salary_profile?.pf_number || '—'} · ESIC {payslip.employee.salary_profile?.esic_number || '—'} · IFSC {payslip.employee.salary_profile?.ifsc || '—'}</DetailField>
        </div>
      </DetailSection>
      <DetailSection eyebrow="Locked calculation snapshot" title="Pay summary">
        <DetailMetrics>
          <DetailMetric label="Gross pay" value={formatMoney(payslip.gross_minor, currency)} />
          <DetailMetric label="Total deductions" value={formatMoney(payslip.deductions_minor, currency)} />
          <DetailMetric label="Net pay" value={formatMoney(payslip.net_minor, currency)} />
          <DetailMetric label="Employer cost" value={formatMoney(payslip.payroll_run.employer_cost_minor, currency)} />
        </DetailMetrics>
      </DetailSection>
      <DetailSection eyebrow="Calculation components" title="Earnings and deductions">
        <div className="table-wrap"><table><thead><tr><th>Component</th><th>Amount</th><th>Category</th></tr></thead><tbody>
          {componentRows.map(([label, key]) => <tr key={key}><td>{label}</td><td>{formatMoney(Number(payslip.calculation_trace[key] || 0), currency)}</td><td>{key.startsWith('employer_') ? 'Employer cost' : key.includes('basic') || key.includes('hra') ? 'Earning' : 'Employee deduction'}</td></tr>)}
        </tbody></table></div>
      </DetailSection>
      <DetailSection eyebrow="Audit and compliance" title="Calculation source">
        <div className="detail-grid">
          <DetailField label="Statutory policy">{String(payslip.calculation_trace.statutory_policy_name || payslip.calculation_trace.statutory_policy_id || 'Not recorded')}</DetailField>
          <DetailField label="Employee country">{payslip.employee.country_code}</DetailField>
          <DetailField label="Snapshot checksum">{payslip.checksum || 'PDF generated on download'}</DetailField>
        </div>
      </DetailSection>
    </DetailPage>
  )
}
