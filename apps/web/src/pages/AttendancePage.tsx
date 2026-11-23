import { useCallback, useEffect, useState } from 'react'
import type { FormEvent } from 'react'
import { api } from '../lib/api'
import { useAuth } from '../lib/auth'
import { StatusPill } from '../components/StatusPill'
import type { AttendanceImport, AttendanceRecord, PageMeta } from '../types'

export function AttendancePage({ organizationId }: { organizationId: number | null }) {
  const { token } = useAuth()
  const [imports, setImports] = useState<AttendanceImport[]>([])
  const [records, setRecords] = useState<AttendanceRecord[]>([])
  const [period, setPeriod] = useState(() => new Date().toISOString().slice(0, 7))
  const [source, setSource] = useState('workday')
  const [payload, setPayload] = useState('[\n  {"employee_number":"EMP-00001","present_days":28,"lop_days":2,"compoff_days":0,"external_id":"WD-1001"}\n]')
  const [error, setError] = useState<string | null>(null)
  const [page, setPage] = useState(1)
  const [meta, setMeta] = useState<PageMeta>({ page: 1, per_page: 25, total: 0, total_pages: 0 })
  const [busy, setBusy] = useState(false)

  const load = useCallback(async (requestedPage = page) => {
    if (!token || !organizationId) {
      setImports([])
      setRecords([])
      return
    }

    const [importRows, attendancePage] = await Promise.all([
      api<AttendanceImport[]>(`/attendance_imports?organization_id=${organizationId}`, token),
      api<{ data: AttendanceRecord[]; meta: PageMeta }>(`/attendance_records?organization_id=${organizationId}&page=${requestedPage}&per_page=25`, token),
    ])
    setImports(importRows)
    setRecords(attendancePage.data)
    setMeta(attendancePage.meta)
    setError(null)
  }, [token, organizationId, page])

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

  return (
    <>
      {error && <div className="error" role="alert">{error}</div>}
      <article className="table-card form-card">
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
      </article>
      <article className="table-card">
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
      </article>
      <article className="table-card">
        <div className="table-heading"><div><p className="eyebrow">Facts used in payroll</p><h2>Attendance records</h2></div></div>
        <div className="table-wrap">
          <table>
            <thead><tr><th>Employee</th><th>Period</th><th>Present</th><th>LOP</th><th>Comp-off</th><th>Source</th></tr></thead>
            <tbody>
              {records.map((record) => (
                <tr key={record.id}>
                  <td>{record.employee_number}<div className="muted">{record.employee_name}</div></td>
                  <td>{record.period}</td>
                  <td>{record.present_days}</td>
                  <td>{record.lop_days}</td>
                  <td>{record.compoff_days}</td>
                  <td>{record.source}</td>
                </tr>
              ))}
              {records.length === 0 && <tr><td colSpan={6} className="table-message">No attendance facts for this page.</td></tr>}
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
