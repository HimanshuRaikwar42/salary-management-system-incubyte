import { useCallback, useEffect, useState } from 'react'
import type { FormEvent } from 'react'
import { api } from '../lib/api'
import { useAuth } from '../lib/auth'
import { StatusPill } from '../components/StatusPill'
import type { AttendanceImport, AttendanceRecord, PageMeta } from '../types'

export function AttendancePage({
  organizationId,
  organizationName,
}: {
  organizationId: number | null
  organizationName?: string
}) {
  const { token, user } = useAuth()
  const isEmployee = user?.role === 'employee'
  const [imports, setImports] = useState<AttendanceImport[]>([])
  const [records, setRecords] = useState<AttendanceRecord[]>([])
  const [currentMonth] = useState(() => new Date().toISOString().slice(0, 7))
  const [period, setPeriod] = useState(currentMonth)
  const [presentDays, setPresentDays] = useState('')
  const [lopDays, setLopDays] = useState('')
  const [compoffDays, setCompoffDays] = useState('0')
  const [source, setSource] = useState('workday')
  const [payload, setPayload] = useState('[\n  {"employee_number":"EMP-00001","present_days":28,"lop_days":2,"compoff_days":0,"external_id":"WD-1001"}\n]')
  const [error, setError] = useState<string | null>(null)
  const [notice, setNotice] = useState<string | null>(null)
  const [page, setPage] = useState(1)
  const [meta, setMeta] = useState<PageMeta>({ page: 1, per_page: 25, total: 0, total_pages: 0 })
  const [busy, setBusy] = useState(false)

  const load = useCallback(async (requestedPage = page) => {
    if (!token || !organizationId) {
      setImports([])
      setRecords([])
      return
    }

    const attendanceRequest = api<{ data: AttendanceRecord[]; meta: PageMeta }>(
      `/attendance_records?organization_id=${organizationId}&page=${requestedPage}&per_page=25`,
      token,
    )
    let importRows: AttendanceImport[] = []
    let attendancePage: { data: AttendanceRecord[]; meta: PageMeta }
    if (isEmployee) {
      attendancePage = await attendanceRequest
    } else {
      const results = await Promise.all([
        api<AttendanceImport[]>(`/attendance_imports?organization_id=${organizationId}`, token),
        attendanceRequest,
      ])
      importRows = results[0]
      attendancePage = results[1]
    }
    setImports(importRows)
    setRecords(attendancePage.data)
    setMeta(attendancePage.meta)
    setError(null)
  }, [token, organizationId, page, isEmployee])

  useEffect(() => {
    load().catch((caught) => setError(caught instanceof Error ? caught.message : 'Could not load attendance'))
  }, [load])

  async function importRecords(event: FormEvent) {
    event.preventDefault()
    if (!token || !organizationId || busy) return
    setBusy(true)
    try {
      const recordsJson: unknown = JSON.parse(payload)
      if (!Array.isArray(recordsJson)) throw new Error('Attendance data must be a JSON array of records')
      await api('/attendance_imports', token, {
        method: 'POST',
        body: JSON.stringify({ organization_id: organizationId, period, source, records: recordsJson, notes: 'Imported from HRIS connector UI' }),
      })
      setError(null)
      setPage(1)
      await load(1)
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not import attendance')
    } finally {
      setBusy(false)
    }
  }

  useEffect(() => {
    if (!isEmployee) return
    const existing = records.find((record) => record.period === period)
    setPresentDays(existing ? String(existing.present_days) : '')
    setLopDays(existing ? String(existing.lop_days) : '')
    setCompoffDays(existing ? String(existing.compoff_days) : '0')
  }, [isEmployee, period, records])

  async function submitAttendance(event: FormEvent) {
    event.preventDefault()
    if (!token || !organizationId || busy) return
    const monthDays = new Date(Number(period.slice(0, 4)), Number(period.slice(5, 7)), 0).getDate()
    if (Number(presentDays) + Number(lopDays) > monthDays) {
      setError(`Present and loss-of-pay days cannot exceed ${monthDays} for this month.`)
      return
    }

    setBusy(true)
    try {
      const record = await api<AttendanceRecord>('/attendance_records', token, {
        method: 'POST',
        body: JSON.stringify({
          period,
          present_days: Number(presentDays),
          lop_days: Number(lopDays),
          compoff_days: Number(compoffDays || 0),
        }),
      })
      setError(null)
      setNotice(`Attendance for ${record.period} was submitted and is waiting for HR review.`)
      setPage(1)
      await load(1)
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not submit attendance')
    } finally {
      setBusy(false)
    }
  }

  async function reviewAttendance(record: AttendanceRecord, decision: 'approve' | 'reject') {
    if (!token || busy) return
    const reviewNotes = decision === 'reject' ? window.prompt('Enter a reason for rejecting this attendance submission:')?.trim() : undefined
    if (decision === 'reject' && !reviewNotes) return

    setBusy(true)
    try {
      await api(`/attendance_records/${record.id}/${decision}`, token, {
        method: 'POST',
        body: JSON.stringify(decision === 'reject' ? { review_notes: reviewNotes } : {}),
      })
      setError(null)
      setNotice(`Attendance for ${record.employee_number} (${record.period}) was ${decision === 'approve' ? 'approved' : 'rejected'}.`)
      await load()
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not review attendance')
    } finally {
      setBusy(false)
    }
  }

  return (
    <>
      {error && <div className="error" role="alert">{error}</div>}
      {notice && <div className="success" role="status">{notice}</div>}
      {isEmployee ? (
        <article className="table-card form-card">
          <div className="table-heading"><div><p className="eyebrow">Employee self-service</p><h2>Submit monthly attendance</h2></div></div>
          <p className="muted">{user?.employee_name} · {user?.employee_number} · {organizationName || 'Your organization'} · Country: {user?.employee_country_code || '—'}</p>
          <form className="stack-form" onSubmit={(event) => void submitAttendance(event)}>
            <div className="form-grid">
              <label>Payroll period<input type="month" max={currentMonth} value={period} onChange={(event) => setPeriod(event.target.value)} required /></label>
              <label>Present days<input type="number" min="0" max="31" step="0.5" value={presentDays} onChange={(event) => setPresentDays(event.target.value)} required /></label>
              <label>Loss-of-pay days<input type="number" min="0" max="31" step="0.5" value={lopDays} onChange={(event) => setLopDays(event.target.value)} required /></label>
              <label>Comp-off days<input type="number" min="0" max="31" step="0.5" value={compoffDays} onChange={(event) => setCompoffDays(event.target.value)} required /></label>
            </div>
            <p className="muted">HR must approve the submission before payroll uses it. Approved attendance is matched to your organization and employee country, then the active country policy is applied during payroll calculation.</p>
            <button className="primary" type="submit" disabled={busy || !organizationId || records.some((record) => record.period === period && record.status === 'approved')}>{busy ? 'Submitting…' : records.some((record) => record.period === period && record.status === 'approved') ? 'Attendance already approved' : 'Submit attendance for review'}</button>
          </form>
        </article>
      ) : <article className="table-card form-card">
        <div className="table-heading"><div><p className="eyebrow">Integrations</p><h2>Import attendance / leave</h2></div></div>
        <form className="stack-form" onSubmit={(event) => void importRecords(event)}>
          <div className="form-grid">
            <label>Period<input type="month" value={period} onChange={(event) => setPeriod(event.target.value)} /></label>
            <label>Source
              <select value={source} onChange={(event) => setSource(event.target.value)}>
                <option value="workday">Workday</option>
                <option value="bamboohr">BambooHR</option>
                <option value="manual">Manual upload</option>
              </select>
            </label>
          </div>
          <label>External records JSON
            <textarea rows={8} value={payload} onChange={(event) => setPayload(event.target.value)} />
          </label>
          <button className="primary" type="submit" disabled={busy || !organizationId}>{busy ? 'Importing…' : 'Sync attendance'}</button>
          <p className="muted">The same payload is accepted by <code>POST /api/v1/integrations/attendance</code> for scheduled HRIS jobs.</p>
        </form>
      </article>}
      {!isEmployee && <article className="table-card">
        <div className="table-heading"><div><p className="eyebrow">Inbound batches</p><h2>Import history</h2></div></div>
        <div className="table-wrap">
          <table>
            <thead><tr><th>Period</th><th>Source</th><th>Status</th><th>Loaded</th><th>Errors</th></tr></thead>
            <tbody>
              {imports.map((record) => (
                <tr key={record.id}>
                  <td>{record.period}</td>
                  <td>{record.source}</td>
                  <td><StatusPill value={record.status} /></td>
                  <td>{record.record_count}</td>
                  <td>{record.error_count}{record.notes && <details><summary>Details</summary><pre>{record.notes}</pre></details>}</td>
                </tr>
              ))}
              {imports.length === 0 && <tr><td colSpan={5} className="table-message">No attendance imports yet.</td></tr>}
            </tbody>
          </table>
        </div>
      </article>}
      <article className="table-card">
        <div className="table-heading"><div><p className="eyebrow">{isEmployee ? 'My submissions' : 'Review and payroll facts'}</p><h2>{isEmployee ? 'My attendance history' : 'Attendance records'}</h2></div></div>
        <div className="table-wrap">
          <table>
            <thead><tr>{!isEmployee && <th>Employee</th>}<th>Country</th><th>Period</th><th>Present</th><th>LOP</th><th>Comp-off</th><th>Status</th><th>Source / review</th>{!isEmployee && <th>Actions</th>}</tr></thead>
            <tbody>
              {records.map((record) => (
                <tr key={record.id}>
                  {!isEmployee && <td>{record.employee_number}<div className="muted">{record.employee_name}</div></td>}
                  <td>{record.employee_country_code}</td>
                  <td>{record.period}</td>
                  <td>{record.present_days}</td>
                  <td>{record.lop_days}</td>
                  <td>{record.compoff_days}</td>
                  <td><StatusPill value={record.status} /></td>
                  <td>{record.source}{record.review_notes && <div className="muted">{record.review_notes}</div>}{record.reviewed_by && <div className="muted">Reviewed by {record.reviewed_by}</div>}</td>
                  {!isEmployee && <td className="directory-actions">{record.status === 'pending' && <><button className="page-button" type="button" disabled={busy} onClick={() => void reviewAttendance(record, 'approve')}>Approve</button><button className="page-button" type="button" disabled={busy} onClick={() => void reviewAttendance(record, 'reject')}>Reject</button></>}</td>}
                </tr>
              ))}
              {records.length === 0 && <tr><td colSpan={isEmployee ? 7 : 9} className="table-message">{isEmployee ? 'No attendance submissions yet.' : 'No attendance facts for this page.'}</td></tr>}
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
