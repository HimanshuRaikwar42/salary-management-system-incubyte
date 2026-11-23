import { useCallback, useEffect, useState } from 'react'
import { useParams } from 'react-router-dom'
import { api } from '../lib/api'
import { formatMoney } from '../lib/money'
import { useAuth } from '../lib/auth'
import { StatusPill } from '../components/StatusPill'
import type { PageMeta, PayrollItem, PayrollRun } from '../types'
import { Link } from 'react-router-dom'

type RunDetail = PayrollRun & { items: PayrollItem[]; item_count: number; meta: PageMeta; organization?: { name: string; legal_name: string | null; country_code: string; default_currency: string } }

export function PayrollRunDetailPage({ currency }: { currency: string }) {
  const { id } = useParams()
  const { token } = useAuth()
  const [run, setRun] = useState<RunDetail | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState<string | null>(null)
  const [page, setPage] = useState(1)

  const load = useCallback(async (requestedPage = page) => {
    if (!token || !id) return
    setRun(await api<RunDetail>(`/payroll_runs/${id}?page=${requestedPage}&per_page=25`, token))
  }, [token, id, page])

  useEffect(() => {
    load().catch((caught) => setError(caught instanceof Error ? caught.message : 'Could not load run'))
  }, [load])

  async function transition(action: 'recalculate' | 'submit' | 'approve' | 'lock') {
    if (!token || !id) return
    setBusy(action)
    try {
      await api(`/payroll_runs/${id}/${action}`, token, { method: 'POST' })
      setError(null)
      setPage(1)
      await load(1)
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : `Could not ${action} payroll`)
    } finally {
      setBusy(null)
    }
  }

  async function createBatch() {
    if (!token || !run) return
    setBusy('batch')
    try {
      await api('/payment_batches', token, { method: 'POST', body: JSON.stringify({ payroll_run_id: run.id, bank_format: 'neft_csv' }) })
      setError(null)
      await load()
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not create payment batch')
    } finally {
      setBusy(null)
    }
  }

  if (!run) return error ? <div className="error" role="alert">{error}</div> : <p>Loading payroll run…</p>

  return (
    <>
      {error && <div className="error" role="alert">{error}</div>}
      <article className="table-card">
        <div className="table-heading">
          <div>
            <p className="eyebrow">{run.organization?.name || 'Payroll'} · Run #{run.id}</p>
            <h2>{run.period} · {run.run_type}</h2>
          </div>
          <div className="directory-actions">
            <StatusPill value={run.status} />
            {run.actions.recalculate && <button className="page-button" disabled={busy !== null} onClick={() => void transition('recalculate')}>{busy === 'recalculate' ? 'Recalculating…' : 'Recalculate after resolving exceptions'}</button>}
            {run.actions.submit && <button className="primary" disabled={busy !== null} onClick={() => void transition('submit')}>{busy === 'submit' ? 'Submitting…' : 'Submit for approval'}</button>}
            {run.actions.approve && <button className="primary" disabled={busy !== null} onClick={() => void transition('approve')}>{busy === 'approve' ? 'Approving…' : 'Approve'}</button>}
            {run.actions.lock && <button className="primary" disabled={busy !== null} onClick={() => void transition('lock')}>{busy === 'lock' ? 'Locking…' : 'Lock & generate payslips'}</button>}
            {run.actions.create_payment_batch && <button className="page-button" disabled={busy !== null} onClick={() => void createBatch()}>{busy === 'batch' ? 'Creating…' : 'Create payment batch'}</button>}
          </div>
        </div>
        <div className="cards inset-cards">
          <article><span>Gross</span><strong>{formatMoney(run.gross_minor, currency)}</strong></article>
          <article><span>Deductions</span><strong>{formatMoney(run.deductions_minor, currency)}</strong></article>
          <article><span>Net</span><strong>{formatMoney(run.net_minor, currency)}</strong></article>
          <article><span>Employer cost</span><strong>{formatMoney(run.employer_cost_minor, currency)}</strong></article>
        </div>
        <div className="table-wrap">
          <table>
            <thead><tr><th>Employee</th><th>Status</th><th>Payable / period days</th><th>LOP / comp-off</th><th>Basic / HRA</th><th>PF / ESIC / PT / TDS</th><th>Gross</th><th>Deductions</th><th>Net</th><th>Employer cost</th></tr></thead>
            <tbody>
              {run.items.map((item) => (
                <tr key={item.id}>
                  <td><Link to={`/employees/${item.employee_id}`}>{item.employee_number}<div className="muted">{item.employee}</div></Link></td>
                  <td><StatusPill value={item.status} /></td>
                  <td>{item.payable_days} / {item.period_days}</td>
                  <td>{item.lop_days} / {item.compoff_days}</td>
                  <td>{formatMoney(Number(item.calculation.basic_minor || 0), item.currency)} / {formatMoney(Number(item.calculation.hra_minor || 0), item.currency)}</td>
                  <td>{['employee_pf_minor', 'employee_esic_minor', 'pt_minor', 'tds_minor'].map((key) => formatMoney(Number(item.calculation[key] || 0), item.currency)).join(' / ')}</td>
                  <td>{formatMoney(item.gross_minor, item.currency)}</td>
                  <td>{formatMoney(item.deductions_minor, item.currency)}</td>
                  <td>{formatMoney(item.net_minor, item.currency)}</td>
                  <td>{formatMoney(item.employer_cost_minor, item.currency)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        <div className="pagination">
          <div className="pagination-controls">
            <button className="page-button" type="button" disabled={page <= 1} onClick={() => setPage(1)}>First</button>
            <button className="page-button" type="button" disabled={page <= 1} onClick={() => setPage((current) => current - 1)}>Previous</button>
            <span className="page-count">Page {run.meta.page} of {run.meta.total_pages || 1} · {run.item_count} employees</span>
            <button className="page-button" type="button" disabled={page >= run.meta.total_pages} onClick={() => setPage((current) => current + 1)}>Next</button>
            <button className="page-button" type="button" disabled={page >= run.meta.total_pages} onClick={() => setPage(run.meta.total_pages)}>Last</button>
          </div>
          <div className="pagination-controls"><Link to="/payroll-runs">Back to all runs</Link><Link to="/payslips">View payslips</Link></div>
        </div>
      </article>
    </>
  )
}
