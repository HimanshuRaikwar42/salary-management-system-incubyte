import { useEffect, useState } from 'react'
import { Link, useParams } from 'react-router-dom'
import { StatusPill } from '../components/StatusPill'
import { api } from '../lib/api'
import { formatMoney } from '../lib/money'
import { useAuth } from '../lib/auth'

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
    <article className="table-card">
      <div className="table-heading"><div><p className="eyebrow">{structure.organization.name} · Salary structure #{structure.id}</p><h2>{structure.employee_name}</h2><p className="muted">{structure.employee_number} · {structure.employee.designation || 'Employee'} · {structure.employee.department || 'No department'}</p></div><StatusPill value={structure.status} /></div>
      <div className="cards inset-cards">
        <article><span>Monthly CTC</span><strong>{formatMoney(structure.ctc_minor, structure.currency || currency)}</strong></article>
        <article><span>Monthly basic</span><strong>{formatMoney(structure.basic_minor, structure.currency || currency)}</strong></article>
        <article><span>Monthly HRA</span><strong>{formatMoney(structure.hra_minor, structure.currency || currency)}</strong></article>
      </div>
      <div className="form-grid">
        <p><strong>Employee email</strong><br />{structure.employee.email}</p><p><strong>Effective period</strong><br />{structure.effective_from} – {structure.effective_to || 'Current'}</p>
        <p><strong>Appraisal date</strong><br />{structure.appraisal_date || '—'}</p><p><strong>Next appraisal</strong><br />{structure.next_appraisal_date || '—'}</p>
        <p><strong>Notice period</strong><br />{structure.notice_period ? `${structure.notice_period} days` : '—'}</p><p><strong>Service agreement</strong><br />{structure.service_agreement == null ? '—' : structure.service_agreement ? 'Yes' : 'No'}</p>
        <p><strong>Approved by</strong><br />{structure.approval.approved_by || 'Not approved'}</p><p><strong>Approved at</strong><br />{structure.approval.approved_at || '—'}</p>
      </div>
      <p><strong>Appraisal note</strong><br />{structure.appraisal_note || '—'}</p>
      <Link to={`/employees/${structure.employee_id}`}>View employee record</Link>
    </article>
  )
}
