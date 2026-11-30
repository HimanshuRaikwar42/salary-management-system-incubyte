import { useCallback, useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { api } from '../lib/api'
import { formatMoney } from '../lib/money'
import { useAuth } from '../lib/auth'
import { StatusPill } from '../components/StatusPill'
import { BackgroundOperationNotice } from '../components/BackgroundOperationNotice'
import { Pagination } from '../components/Pagination'
import type { BackgroundOperation, PageMeta, Paginated, PayrollRun } from '../types'

export function PayrollRunsPage({ organizationId, currency }: { organizationId: number | null; currency: string }) {
  const { token } = useAuth()
  const [runs, setRuns] = useState<PayrollRun[]>([])
  const [page, setPage] = useState(1)
  const [meta, setMeta] = useState<PageMeta>({ page: 1, per_page: 25, total: 0, total_pages: 0 })
  const [period, setPeriod] = useState(() => new Date().toISOString().slice(0, 7))
  const [runType, setRunType] = useState('regular')
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)
  const [loading, setLoading] = useState(true)
  const [operationId, setOperationId] = useState<number | null>(null)
  const [operationActive, setOperationActive] = useState(false)

  const load = useCallback(async (requestedPage = page) => {
    if (!token || !organizationId) {
      setLoading(false)
      setRuns([])
      setMeta({ page: 1, per_page: 25, total: 0, total_pages: 0 })
      return
    }

    setLoading(true)
    try {
      const result = await api<Paginated<PayrollRun>>(`/payroll_runs?organization_id=${organizationId}&page=${requestedPage}&per_page=25`, token)
      setRuns(result.data)
      setMeta(result.meta)
      setError(null)
    } finally {
      setLoading(false)
    }
  }, [token, organizationId, page])

  const operationFinished = useCallback((operation: BackgroundOperation) => {
    setOperationActive(false)
    if (operation.status === 'completed') void load()
  }, [load])

  useEffect(() => {
    load().catch((caught) => setError(caught instanceof Error ? caught.message : 'Could not load payroll runs'))
  }, [load])

  async function prepare() {
    if (!token || !organizationId) return
    setBusy(true)
    setOperationId(null)
    try {
      const operation = await api<BackgroundOperation>('/payroll_runs', token, { method: 'POST', body: JSON.stringify({ organization_id: organizationId, period, run_type: runType }) })
      setOperationId(operation.id)
      setOperationActive(true)
      setError(null)
      setPage(1)
      await load(1)
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not prepare payroll')
    } finally {
      setBusy(false)
    }
  }

  return (
    <article className="table-card">
      <div className="table-heading">
        <div><p className="eyebrow">Cycle control</p><h2>Payroll runs</h2></div>
        <div className="directory-actions">
          <label className="search-label">Period <input type="month" value={period} onChange={(event) => setPeriod(event.target.value)} /></label>
          <label className="search-label">Run type
            <select value={runType} onChange={(event) => setRunType(event.target.value)}>
              <option value="regular">Regular payroll</option>
              <option value="final_settlement">Final settlement</option>
              <option value="correction">Correction</option>
            </select>
          </label>
          <button className="primary" type="button" disabled={busy || operationActive || !organizationId || !period} onClick={() => void prepare()}>{busy ? 'Queueing…' : 'Prepare payroll'}</button>
        </div>
      </div>
      {error && <div className="error inset" role="alert">{error}</div>}
      {operationId !== null && token && <BackgroundOperationNotice operationId={operationId} token={token} onFinished={operationFinished} />}
      <div className="table-wrap">
        <table>
          <thead><tr><th>Period</th><th>Type</th><th>Status</th><th>Headcount</th><th>Exceptions</th><th>Net</th></tr></thead>
          <tbody>
            {runs.map((run) => (
              <tr key={run.id}>
                <td><Link to={`/payroll-runs/${run.id}`}>{run.period}</Link></td>
                <td>{run.run_type}</td>
                <td><StatusPill value={run.processing ? 'processing' : run.status} /></td>
                <td>{run.headcount}</td>
                <td>{run.exception_count}</td>
                <td>{formatMoney(run.net_minor, currency)}</td>
              </tr>
            ))}
            {!loading && runs.length === 0 && <tr><td colSpan={6} className="table-message">{organizationId ? 'No payroll runs yet. Prepare a cycle to get started.' : 'Select an organization to view payroll runs.'}</td></tr>}
            {loading && <tr><td colSpan={6} className="table-message">Loading payroll runs…</td></tr>}
          </tbody>
        </table>
      </div>
      <Pagination meta={meta} onPageChange={(requestedPage) => { setPage(requestedPage); void load(requestedPage) }} />
    </article>
  )
}
