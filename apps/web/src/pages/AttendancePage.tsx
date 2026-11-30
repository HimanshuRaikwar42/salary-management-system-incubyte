import { useCallback, useEffect, useState } from 'react'
import type { FormEvent } from 'react'
import { api } from '../lib/api'
import { useAuth } from '../lib/auth'
import { StatusPill } from '../components/StatusPill'
import { BackgroundOperationNotice } from '../components/BackgroundOperationNotice'
import { Pagination } from '../components/Pagination'
import type { AttendanceImport, AttendanceRecord, BackgroundOperation, Employee, PageMeta, Paginated } from '../types'

type AttendanceImportRow = {
  id: number
  employeeNumber: string
  lopDays: string
  compoffDays: string
  externalId: string
}

function createAttendanceImportRow(id: number): AttendanceImportRow {
  return { id, employeeNumber: '', lopDays: '0', compoffDays: '0', externalId: '' }
}

function getPeriodDays(period: string): number {
  if (!/^\d{4}-(0[1-9]|1[0-2])$/.test(period)) return 0
  return new Date(Number(period.slice(0, 4)), Number(period.slice(5, 7)), 0).getDate()
}

function getPresentDays(periodDays: number, lopDays: string): number {
  return Math.max(periodDays - (Number(lopDays) || 0), 0)
}

function AttendanceEmployeePicker({
  employees,
  loading,
  error,
  value,
  excludedEmployeeNumbers,
  onChange,
}: {
  employees: Employee[]
  loading: boolean
  error: string | null
  value: string
  excludedEmployeeNumbers: string[]
  onChange: (employeeNumber: string) => void
}) {
  const availableEmployees = employees.filter(
    (employee) => employee.employee_number === value || !excludedEmployeeNumbers.includes(employee.employee_number),
  )

  return (
    <div className="employee-picker">
      <label>Employee
        <select
          value={value}
          onChange={(event) => onChange(event.target.value)}
          required
          disabled={loading || employees.length === 0}
        >
          <option value="">{loading ? 'Loading employees…' : 'Select an employee'}</option>
          {value && !employees.some((employee) => employee.employee_number === value) && (
            <option value={value}>{value}</option>
          )}
          {availableEmployees.map((employee) => (
            <option key={employee.id} value={employee.employee_number}>
              {employee.name} · {employee.employee_number}
            </option>
          ))}
        </select>
      </label>
      {error && <p className="error" role="alert">{error}</p>}
      {!loading && !error && employees.length === 0 && (
        <p className="muted">No employees found for this organization.</p>
      )}
    </div>
  )
}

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
  const [importPage, setImportPage] = useState(1)
  const [importMeta, setImportMeta] = useState<PageMeta>({ page: 1, per_page: 25, total: 0, total_pages: 0 })
  const [records, setRecords] = useState<AttendanceRecord[]>([])
  const [currentMonth] = useState(() => new Date().toISOString().slice(0, 7))
  const [period, setPeriod] = useState(currentMonth)
  const [lopDays, setLopDays] = useState('0')
  const [compoffDays, setCompoffDays] = useState('0')
  const [source, setSource] = useState('workday')
  const requiresExternalReference = source === 'workday' || source === 'bamboohr'
  const [importRows, setImportRows] = useState<AttendanceImportRow[]>([createAttendanceImportRow(1)])
  const [operationId, setOperationId] = useState<number | null>(null)
  const [operationActive, setOperationActive] = useState(false)
  const [employees, setEmployees] = useState<Employee[]>([])
  const [employeeSearch, setEmployeeSearch] = useState('')
  const [employeePage, setEmployeePage] = useState(1)
  const [employeeMeta, setEmployeeMeta] = useState<PageMeta>({ page: 1, per_page: 25, total: 0, total_pages: 0 })
  const [employeesLoading, setEmployeesLoading] = useState(false)
  const [employeesError, setEmployeesError] = useState<string | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [notice, setNotice] = useState<string | null>(null)
  const [page, setPage] = useState(1)
  const [meta, setMeta] = useState<PageMeta>({ page: 1, per_page: 25, total: 0, total_pages: 0 })
  const [busy, setBusy] = useState(false)
  const periodDays = getPeriodDays(period)

  const load = useCallback(async (requestedPage = page, requestedImportPage = importPage) => {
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
        api<Paginated<AttendanceImport>>(`/attendance_imports?organization_id=${organizationId}&page=${requestedImportPage}&per_page=25`, token),
        attendanceRequest,
      ])
      importRows = results[0].data
      setImportMeta(results[0].meta)
      attendancePage = results[1]
    }
    setImports(importRows)
    setRecords(attendancePage.data)
    setMeta(attendancePage.meta)
    setError(null)
  }, [token, organizationId, page, importPage, isEmployee])

  const operationFinished = useCallback(() => {
    setOperationActive(false)
    void load(1, 1)
  }, [load])

  useEffect(() => {
    load().catch((caught) => setError(caught instanceof Error ? caught.message : 'Could not load attendance'))
  }, [load])

  useEffect(() => {
    let active = true
    if (!token || !organizationId || isEmployee) {
      setEmployees([])
      setEmployeeMeta({ page: 1, per_page: 25, total: 0, total_pages: 0 })
      setEmployeesLoading(false)
      setEmployeesError(null)
      return () => { active = false }
    }
    const accessToken = token
    const selectedOrganizationId = organizationId

    async function loadEmployees() {
      setEmployeesLoading(true)
      setEmployeesError(null)
      try {
        const query = new URLSearchParams({
          organization_id: String(selectedOrganizationId),
          page: String(employeePage),
          per_page: '25',
          search: employeeSearch,
        })
        const result = await api<Paginated<Employee>>(`/employees?${query}`, accessToken)
        if (active) {
          setEmployees(result.data)
          setEmployeeMeta(result.meta)
        }
      } catch (caught) {
        if (active) setEmployeesError(caught instanceof Error ? caught.message : 'Could not load employees')
      } finally {
        if (active) setEmployeesLoading(false)
      }
    }

    void loadEmployees()
    return () => { active = false }
  }, [token, organizationId, isEmployee, employeePage, employeeSearch])

  async function importRecords(event: FormEvent) {
    event.preventDefault()
    if (!token || !organizationId || busy) return

    setOperationId(null)
    if (importRows.some((row) => !row.employeeNumber)) {
      setError('Choose an employee from the search results for every attendance row.')
      return
    }

    const employeeNumbers = importRows.map((row) => row.employeeNumber.trim().toLowerCase())
    if (new Set(employeeNumbers).size !== employeeNumbers.length) {
      setError('Each employee can only appear once in an import. Remove any duplicate employee numbers.')
      return
    }

    if (importRows.some((row) => Number(row.lopDays) > periodDays)) {
      setError(`Loss-of-pay days cannot exceed ${periodDays} for this month.`)
      return
    }

    setBusy(true)
    try {
      const operation = await api<BackgroundOperation>('/attendance_imports', token, {
        method: 'POST',
        body: JSON.stringify({
          organization_id: organizationId,
          period,
          source,
          records: importRows.map((row) => ({
            employee_number: row.employeeNumber.trim(),
            present_days: getPresentDays(periodDays, row.lopDays),
            lop_days: Number(row.lopDays),
            compoff_days: Number(row.compoffDays || 0),
            external_id: row.externalId.trim() || undefined,
          })),
          notes: 'Entered using attendance import form',
        }),
      })
      setOperationId(operation.id)
      setOperationActive(true)
      setError(null)
      setPage(1)
      setImportPage(1)
      await load(1, 1)
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not import attendance')
    } finally {
      setBusy(false)
    }
  }

  useEffect(() => {
    if (!isEmployee) return
    const existing = records.find((record) => record.period === period)
    setLopDays(existing ? String(existing.lop_days) : '0')
    setCompoffDays(existing ? String(existing.compoff_days) : '0')
  }, [isEmployee, period, records])

  async function submitAttendance(event: FormEvent) {
    event.preventDefault()
    if (!token || !organizationId || busy) return
    if (Number(lopDays) > periodDays) {
      setError(`Loss-of-pay days cannot exceed ${periodDays} for this month.`)
      return
    }

    setBusy(true)
    try {
      const record = await api<AttendanceRecord>('/attendance_records', token, {
        method: 'POST',
        body: JSON.stringify({
          period,
          present_days: getPresentDays(periodDays, lopDays),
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
      {operationId !== null && token && <BackgroundOperationNotice operationId={operationId} token={token} onFinished={operationFinished} />}
      {isEmployee ? (
        <article className="table-card form-card">
          <div className="table-heading"><div><p className="eyebrow">Employee self-service</p><h2>Submit monthly attendance</h2></div></div>
          <p className="muted">{user?.employee_name} · {user?.employee_number} · {organizationName || 'Your organization'} · Country: {user?.employee_country_code || '—'}</p>
          <form className="stack-form" onSubmit={(event) => void submitAttendance(event)}>
            <div className="form-grid">
              <label>Payroll period<input type="month" max={currentMonth} value={period} onChange={(event) => setPeriod(event.target.value)} required /></label>
              <label>Present days (calculated)<input type="number" value={getPresentDays(periodDays, lopDays)} readOnly /></label>
              <label>Loss-of-pay days<input type="number" min="0" max={periodDays} step="0.5" value={lopDays} onChange={(event) => setLopDays(event.target.value)} required /></label>
              <label>Comp-off days<input type="number" min="0" max="31" step="0.5" value={compoffDays} onChange={(event) => setCompoffDays(event.target.value)} required /></label>
            </div>
            <p className="muted">Present days are calculated as {periodDays} calendar days minus loss-of-pay days. Comp-off is counted separately in payroll. HR must approve the submission before payroll uses it.</p>
            <button className="primary" type="submit" disabled={busy || !organizationId || records.some((record) => record.period === period && record.status === 'approved')}>{busy ? 'Submitting…' : records.some((record) => record.period === period && record.status === 'approved') ? 'Attendance already approved' : 'Submit attendance for review'}</button>
          </form>
        </article>
      ) : <article className="table-card form-card">
        <div className="table-heading"><div><p className="eyebrow">Integrations</p><h2>Import attendance / leave</h2></div></div>
        <form className="stack-form" onSubmit={(event) => void importRecords(event)}>
          <div className="form-grid">
            <label>Period<input type="month" value={period} onChange={(event) => setPeriod(event.target.value)} required /></label>
            <label>Source
              <select
                value={source}
                onChange={(event) => {
                  const selectedSource = event.target.value
                  setSource(selectedSource)
                  if (selectedSource === 'manual') {
                    setImportRows((rows) => rows.map((row) => ({ ...row, externalId: '' })))
                  }
                }}
              >
                <option value="workday">Workday</option>
                <option value="bamboohr">BambooHR</option>
                <option value="manual">Manual upload</option>
              </select>
            </label>
          </div>
          <div className="import-instructions">
            <strong>Enter attendance for each employee</strong>
            <p>Select an employee by name and employee number, then enter loss-of-pay and comp-off days. Present days are calculated automatically from the selected month ({periodDays} calendar days).{requiresExternalReference ? ' Enter the employee record reference from the selected HR system.' : ' Manual imports do not need an external reference.'}</p>
          </div>
          <label>Search employees<input type="search" value={employeeSearch} onChange={(event) => { setEmployeeSearch(event.target.value); setEmployeePage(1) }} placeholder="Name or employee number" /></label>
          <div className="import-record-list">
            {importRows.map((row, index) => (
              <section className="import-record" key={row.id} aria-label={`Employee ${index + 1} attendance`}>
                <div className="import-record-heading">
                  <strong>Employee {index + 1}</strong>
                  <button
                    className="page-button"
                    type="button"
                    disabled={busy || importRows.length === 1}
                    onClick={() => setImportRows((rows) => rows.filter((item) => item.id !== row.id))}
                  >
                    Remove
                  </button>
                </div>
                <div className="import-record-fields">
                  {token && organizationId && (
                    <AttendanceEmployeePicker
                      employees={employees}
                      loading={employeesLoading}
                      error={employeesError}
                      value={row.employeeNumber}
                      excludedEmployeeNumbers={importRows
                        .filter((item) => item.id !== row.id)
                        .map((item) => item.employeeNumber)}
                      onChange={(employeeNumber) => setImportRows((rows) => rows.map((item) => item.id === row.id ? { ...item, employeeNumber } : item))}
                    />
                  )}
                  <label>Present days (calculated)
                    <input type="number" value={getPresentDays(periodDays, row.lopDays)} readOnly />
                  </label>
                  <label>Loss-of-pay days
                    <input
                      type="number"
                      min="0"
                      max={periodDays}
                      step="0.5"
                      value={row.lopDays}
                      onChange={(event) => setImportRows((rows) => rows.map((item) => item.id === row.id ? { ...item, lopDays: event.target.value } : item))}
                      required
                    />
                  </label>
                  <label>Comp-off days
                    <input
                      type="number"
                      min="0"
                      max="31"
                      step="0.5"
                      value={row.compoffDays}
                      onChange={(event) => setImportRows((rows) => rows.map((item) => item.id === row.id ? { ...item, compoffDays: event.target.value } : item))}
                      required
                    />
                  </label>
                  {requiresExternalReference && <label>External reference
                    <input
                      type="text"
                      autoComplete="off"
                      placeholder="e.g. WD-1001"
                      value={row.externalId}
                      onChange={(event) => setImportRows((rows) => rows.map((item) => item.id === row.id ? { ...item, externalId: event.target.value } : item))}
                      required
                    />
                  </label>}
                </div>
              </section>
            ))}
          </div>
          <Pagination meta={employeeMeta} onPageChange={setEmployeePage} />
          <div className="import-actions">
            <button
              className="page-button"
              type="button"
              disabled={busy}
              onClick={() => setImportRows((rows) => [...rows, createAttendanceImportRow(Math.max(...rows.map((row) => row.id)) + 1)])}
            >
              Add another employee
            </button>
            <button className="primary" type="submit" disabled={busy || operationActive || !organizationId}>{busy ? 'Queueing…' : 'Import attendance'}</button>
          </div>
          <p className="muted">Scheduled HRIS integrations can continue sending attendance automatically.</p>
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
        <Pagination meta={importMeta} onPageChange={(requestedPage) => { setImportPage(requestedPage); void load(page, requestedPage) }} />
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
