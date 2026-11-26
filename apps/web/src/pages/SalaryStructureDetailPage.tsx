import { useEffect, useState } from 'react'
import { Link, useParams } from 'react-router-dom'
import { StatusPill } from '../components/StatusPill'
import { api } from '../lib/api'
import { formatMoney } from '../lib/money'
import { useAuth } from '../lib/auth'
import { DetailField, DetailHero, DetailMetric, DetailMetrics, DetailPage, DetailSection } from '../components/DetailLayout'

type StructureDetail = {
  id: number
  employee_id: number
  employee_name: string
  employee_number: string
  status: string
  effective_from: string
  effective_to: string | null
  appraisal_date: string | null
  next_appraisal_date: string | null
  notice_period: number | null
  service_agreement: boolean | null
  ctc_minor: number
  currency: string
  basic_minor: number
  hra_minor: number
  appraisal_note: string | null
  employee: { email: string; department: string | null; designation: string | null }
  organization: { name: string; country_code: string; default_currency: string }
  approval: { approved_at: string | null; approved_by: string | null }
}

export function SalaryStructureDetailPage({ currency }: { currency: string }) {
  const { id } = useParams()
  const { token } = useAuth()
  const [structure, setStructure] = useState<StructureDetail | null>(null)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    if (!token || !id) return
    api<StructureDetail>(`/salary_structures/${id}`, token)
      .then(setStructure)
      .catch((caught) => setError(caught instanceof Error ? caught.message : 'Could not load salary structure'))
  }, [token, id])

  if (!structure) return error ? <div className="error" role="alert">{error}</div> : <p>Loading salary structure…</p>

  return (
    <DetailPage>
      <DetailHero
        eyebrow={`${structure.organization.name} · Salary structure #${structure.id}`}
        title={`${structure.employee_name} · ${structure.employee_number}`}
        subtitle={`${structure.employee.designation || 'Employee'} · ${structure.employee.department || 'No department'}`}
        status={<StatusPill value={structure.status} />}
        actions={<Link className="page-button" to={`/employees/${structure.employee_id}`}>View employee</Link>}
      />
      <DetailSection eyebrow="Monthly compensation" title="Salary breakdown">
        <DetailMetrics>
          <DetailMetric label="Monthly CTC" value={formatMoney(structure.ctc_minor, structure.currency || currency)} />
          <DetailMetric label="Monthly basic" value={formatMoney(structure.basic_minor, structure.currency || currency)} />
          <DetailMetric label="Monthly HRA" value={formatMoney(structure.hra_minor, structure.currency || currency)} />
          <DetailMetric label="Currency" value={structure.currency || currency} />
        </DetailMetrics>
      </DetailSection>
      <DetailSection eyebrow="Terms and dates" title="Structure details">
        <div className="detail-grid">
          <DetailField label="Employee email">{structure.employee.email}</DetailField>
          <DetailField label="Effective period">{structure.effective_from} – {structure.effective_to || 'Current'}</DetailField>
          <DetailField label="Appraisal date">{structure.appraisal_date}</DetailField>
          <DetailField label="Next appraisal">{structure.next_appraisal_date}</DetailField>
          <DetailField label="Notice period">{structure.notice_period ? `${structure.notice_period} days` : '—'}</DetailField>
          <DetailField label="Service agreement">{structure.service_agreement == null ? '—' : structure.service_agreement ? 'Yes' : 'No'}</DetailField>
          <DetailField label="Approved by">{structure.approval.approved_by || 'Not approved'}</DetailField>
          <DetailField label="Approved at">{structure.approval.approved_at}</DetailField>
        </div>
      </DetailSection>
      <DetailSection eyebrow="Review notes" title="Appraisal note">
        <p className="detail-note">{structure.appraisal_note || 'No appraisal note recorded.'}</p>
      </DetailSection>
    </DetailPage>
  )
}
