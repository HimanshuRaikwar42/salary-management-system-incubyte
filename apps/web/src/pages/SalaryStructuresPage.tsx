import { useCallback, useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import type { FormEvent } from 'react'
import { api } from '../lib/api'
import { formatMoney } from '../lib/money'
import { useAuth } from '../lib/auth'
import { StatusPill } from '../components/StatusPill'
import { Pagination } from '../components/Pagination'
import type { Employee, PageMeta, Paginated, SalaryStructure } from '../types'

export function SalaryStructuresPage({ organizationId, currency }: { organizationId: number | null; currency: string }) {
  const { token, user } = useAuth()
  const [structures, setStructures] = useState<SalaryStructure[]>([])
  const [employees, setEmployees] = useState<Employee[]>([])
  const [employeeSearch, setEmployeeSearch] = useState('')
  const [employeeQuery, setEmployeeQuery] = useState('')
  const [employeePage, setEmployeePage] = useState(1)
  const [employeeMeta, setEmployeeMeta] = useState<PageMeta>({ page: 1, per_page: 25, total: 0, total_pages: 0 })
  const [page, setPage] = useState(1)
  const [meta, setMeta] = useState<PageMeta>({ page: 1, per_page: 25, total: 0, total_pages: 0 })
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)
  const [editingId, setEditingId] = useState<number | null>(null)
  const [form, setForm] = useState(() => ({
    employee_id: '',
    effective_from: new Date().toISOString().slice(0, 10),
    effective_to: '',
    appraisal_date: '',
    next_appraisal_date: '',
    notice_period: '',
    service_agreement: false,
    ctc: '60000.00',
    basic: '30000.00',
    hra: '15000.00',
    note: '',
  }))

  const load = useCallback(async () => {
    if (!token || !organizationId) {
      setStructures([])
      setEmployees([])
      return
    }

    const employeeParams = new URLSearchParams({ organization_id: String(organizationId), page: String(employeePage), per_page: '25' })
    if (employeeQuery.trim()) employeeParams.set('search', employeeQuery.trim())
    const [structurePage, employeeResult] = await Promise.all([
      api<{ data: SalaryStructure[]; meta: PageMeta }>(`/salary_structures?organization_id=${organizationId}&page=${page}&per_page=25`, token),
      api<Paginated<Employee>>(`/employees?${employeeParams}`, token),
    ])
    setStructures(structurePage.data)
    setMeta(structurePage.meta)
    setEmployees(employeeResult.data)
    setEmployeeMeta(employeeResult.meta)
    setError(null)
  }, [token, organizationId, page, employeeQuery, employeePage])

  useEffect(() => {
    load().catch((caught) => setError(caught instanceof Error ? caught.message : 'Could not load salary structures'))
  }, [load])

  useEffect(() => {
    const timer = window.setTimeout(() => {
      setEmployeeQuery(employeeSearch.trim())
      setEmployeePage(1)
      setPage(1)
    }, 250)
    return () => window.clearTimeout(timer)
  }, [employeeSearch])

  async function createStructure(event: FormEvent) {
    event.preventDefault()
    if (!token || !organizationId || busy) return
    setBusy(true)
    try {
      const attributes = {
        effective_from: form.effective_from,
        effective_to: form.effective_to || null,
        appraisal_date: form.appraisal_date || null,
        next_appraisal_date: form.next_appraisal_date || null,
        notice_period: form.notice_period ? Number(form.notice_period) : null,
        service_agreement: form.service_agreement,
        ctc_minor: Math.round(Number(form.ctc) * 100),
        basic_minor: Math.round(Number(form.basic) * 100),
        hra_minor: Math.round(Number(form.hra) * 100),
        currency,
        appraisal_note: form.note,
      }
      if (editingId) {
        await api(`/salary_structures/${editingId}`, token, { method: 'PATCH', body: JSON.stringify(attributes) })
      } else {
        await api('/salary_structures', token, {
          method: 'POST',
          body: JSON.stringify({ organization_id: organizationId, employee_id: Number(form.employee_id), ...attributes }),
        })
      }
      setEditingId(null)
      setForm({
        employee_id: '',
        effective_from: new Date().toISOString().slice(0, 10),
        effective_to: '',
        appraisal_date: '',
        next_appraisal_date: '',
        notice_period: '',
        service_agreement: false,
        ctc: '60000.00',
        basic: '30000.00',
        hra: '15000.00',
        note: '',
      })
      setError(null)
      await load()
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not create structure')
    } finally {
      setBusy(false)
    }
  }

  function editStructure(structure: SalaryStructure) {
    setEditingId(structure.id)
    setForm({
      employee_id: String(structure.employee_id),
      effective_from: structure.effective_from,
      effective_to: structure.effective_to || '',
      appraisal_date: structure.appraisal_date || '',
      next_appraisal_date: structure.next_appraisal_date || '',
      notice_period: structure.notice_period ? String(structure.notice_period) : '',
      service_agreement: structure.service_agreement || false,
      ctc: (structure.ctc_minor / 100).toFixed(2),
      basic: (structure.basic_minor / 100).toFixed(2),
      hra: (structure.hra_minor / 100).toFixed(2),
      note: structure.appraisal_note || '',
    })
  }

  function resetForm() {
    setEditingId(null)
    setForm({
      employee_id: '',
      effective_from: new Date().toISOString().slice(0, 10),
      effective_to: '',
      appraisal_date: '',
      next_appraisal_date: '',
      notice_period: '',
      service_agreement: false,
      ctc: '60000.00',
      basic: '30000.00',
      hra: '15000.00',
      note: '',
    })
  }

  async function approve(id: number) {
    if (!token) return
    try {
      await api(`/salary_structures/${id}/approve`, token, { method: 'POST' })
      await load()
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not approve structure')
    }
  }

  const canApprove = user?.role === 'admin' || user?.role === 'super_admin'
  const canEdit = canApprove || user?.role === 'hr'

  return (
    <>
      {error && <div className="error" role="alert">{error}</div>}
      {canEdit && <article className="table-card form-card">
        <div className="table-heading"><div><p className="eyebrow">Compensation</p>        <h2>{editingId ? 'Edit salary structure' : 'New salary structure'}</h2></div></div>
        <form className="stack-form" onSubmit={(event) => void createStructure(event)}>
        {!editingId && <>
          <label>Find employee<input type="search" value={employeeSearch} onChange={(event) => setEmployeeSearch(event.target.value)} placeholder="Search name or employee number" /></label>
          <label>Employee
            <select value={form.employee_id} onChange={(event) => setForm({ ...form, employee_id: event.target.value })} required>
              <option value="">Select an employee</option>
              {employees.map((employee) => <option key={employee.id} value={employee.id}>{employee.employee_number} · {employee.name}</option>)}
            </select>
          </label>
          <Pagination meta={employeeMeta} onPageChange={setEmployeePage} />
        </>}
        <div className="form-grid">
          <label>Effective from<input type="date" value={form.effective_from} onChange={(event) => setForm({ ...form, effective_from: event.target.value })} required /></label>
          <label>Effective to<input type="date" min={form.effective_from} value={form.effective_to} onChange={(event) => setForm({ ...form, effective_to: event.target.value })} /></label>
          <label>Appraisal date<input type="date" value={form.appraisal_date} onChange={(event) => setForm({ ...form, appraisal_date: event.target.value })} /></label>
          <label>Next appraisal<input type="date" value={form.next_appraisal_date} onChange={(event) => setForm({ ...form, next_appraisal_date: event.target.value })} /></label>
          <label>Monthly CTC ({currency})<input type="number" min="0" step="0.01" value={form.ctc} onChange={(event) => setForm({ ...form, ctc: event.target.value })} required /></label>
          <label>Monthly basic ({currency})<input type="number" min="0" step="0.01" value={form.basic} onChange={(event) => setForm({ ...form, basic: event.target.value })} required /></label>
          <label>Monthly HRA ({currency})<input type="number" min="0" step="0.01" value={form.hra} onChange={(event) => setForm({ ...form, hra: event.target.value })} required /></label>
          <label>Notice period (days)<input type="number" min="0" step="1" value={form.notice_period} onChange={(event) => setForm({ ...form, notice_period: event.target.value })} /></label>
        </div>
        <label className="checkbox"><input type="checkbox" checked={form.service_agreement} onChange={(event) => setForm({ ...form, service_agreement: event.target.checked })} /> Service agreement applies</label>
        <label>Appraisal note<input value={form.note} onChange={(event) => setForm({ ...form, note: event.target.value })} /></label>
        <p className="muted">Basic and HRA are monthly payroll components. New structures remain pending until an administrator approves them. Editing updates this structure in place; already-calculated payroll totals remain unchanged.</p>
        <div className="directory-actions">
          <button className="primary" type="submit" disabled={busy || (!editingId && !form.employee_id)}>{busy ? 'Saving…' : editingId ? 'Save changes' : 'Create pending structure'}</button>
          {editingId && <button className="page-button" type="button" disabled={busy} onClick={resetForm}>Cancel</button>}
        </div>
        </form>
      </article>}
      <article className="table-card">
        <div className="table-heading"><div><p className="eyebrow">Effective dated</p><h2>Salary structures</h2></div></div>
        <div className="table-wrap">
          <table>
            <thead><tr><th>Employee</th><th>Effective</th><th>CTC</th><th>Basic / HRA</th><th>Status</th><th></th></tr></thead>
            <tbody>
              {structures.map((structure) => (
                <tr key={structure.id}>
                  <td><Link to={`/employees/${structure.employee_id}`}>{structure.employee_number}<div className="muted">{structure.employee_name}</div></Link></td>
                  <td>{structure.effective_from}{structure.effective_to ? ` → ${structure.effective_to}` : ''}</td>
                  <td>{formatMoney(structure.ctc_minor, structure.currency)}</td>
                  <td>{formatMoney(structure.basic_minor, structure.currency)} / {formatMoney(structure.hra_minor, structure.currency)}</td>
                  <td><StatusPill value={structure.status} /></td>
                  <td className="directory-actions">
                    <Link className="page-button" to={`/salary-structures/${structure.id}`}>Details</Link>
                    {canEdit && <button className="page-button" type="button" onClick={() => editStructure(structure)}>Edit</button>}
                    {structure.status === 'pending' && canApprove && <button className="page-button" type="button" onClick={() => void approve(structure.id)}>Approve</button>}
                  </td>
                </tr>
              ))}
              {structures.length === 0 && <tr><td colSpan={6} className="table-message">No salary structures match this organization and page.</td></tr>}
            </tbody>
          </table>
        </div>
        <div className="pagination">
          <span>Showing {meta.total === 0 ? 0 : (meta.page - 1) * meta.per_page + 1}–{Math.min(meta.page * meta.per_page, meta.total)} of {meta.total}</span>
          <div className="pagination-controls">
            <button className="page-button" type="button" disabled={page <= 1} onClick={() => setPage(1)}>First</button>
            <button className="page-button" type="button" disabled={page <= 1} onClick={() => setPage((current) => current - 1)}>Previous</button>
            <span className="page-count">Page {meta.page} of {meta.total_pages || 1}</span>
            <button className="page-button" type="button" disabled={page >= meta.total_pages} onClick={() => setPage((current) => current + 1)}>Next</button>
            <button className="page-button" type="button" disabled={page >= meta.total_pages} onClick={() => setPage(meta.total_pages)}>Last</button>
          </div>
        </div>
      </article>
    </>
  )
}
