import { useCallback, useEffect, useState } from 'react'
import { api, download } from '../lib/api'
import { formatMoney } from '../lib/money'
import { useAuth } from '../lib/auth'
import { StatusPill } from '../components/StatusPill'
import { BackgroundOperationNotice } from '../components/BackgroundOperationNotice'
import type { BackgroundOperation, PaymentBatch } from '../types'

export function PaymentsPage({ organizationId }: { organizationId: number | null }) {
  const { token, user } = useAuth()
  const [batches, setBatches] = useState<PaymentBatch[]>([])
  const [selected, setSelected] = useState<PaymentBatch | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [paymentReference, setPaymentReference] = useState('')
  const [busy, setBusy] = useState(false)
  const [operationId, setOperationId] = useState<number | null>(null)
  const [operationActive, setOperationActive] = useState(false)
  const canPay = user?.role === 'admin' || user?.role === 'super_admin'

  const load = useCallback(async () => {
    if (!token || !organizationId) {
      setBatches([])
      setSelected(null)
      return
    }

    const data = await api<PaymentBatch[]>(`/payment_batches?organization_id=${organizationId}`, token)
    setBatches(data)
    if (data[0]) setSelected(await api<PaymentBatch>(`/payment_batches/${data[0].id}`, token))
    else setSelected(null)
    setError(null)
  }, [token, organizationId])

  const operationFinished = useCallback(() => {
    setOperationActive(false)
    void load()
  }, [load])

  useEffect(() => {
    load().catch((caught) => setError(caught instanceof Error ? caught.message : 'Could not load payment batches'))
  }, [load])

  async function openBatch(id: number) {
    if (!token) return
    try {
      setSelected(await api<PaymentBatch>(`/payment_batches/${id}`, token))
      setError(null)
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not load payment batch')
    }
  }

  async function downloadBatch(batch: PaymentBatch) {
    if (!token) return
    try {
      await download(`/payment_batches/${batch.id}/export`, token, `payment-batch-${batch.id}.csv`)
      setError(null)
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not download bank export')
    }
  }

  async function markPaid() {
    if (!token || !selected || busy) return
    setBusy(true)
    setOperationId(null)
    try {
      const operation = await api<BackgroundOperation>(`/payment_batches/${selected.id}/pay`, token, {
        method: 'POST',
        body: JSON.stringify({ payment_reference: paymentReference }),
      })
      setOperationId(operation.id)
      setOperationActive(true)
      setError(null)
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not mark batch paid')
    } finally {
      setBusy(false)
    }
  }

  return (
    <>
      {error && <div className="error" role="alert">{error}</div>}
      {operationId !== null && token && <BackgroundOperationNotice operationId={operationId} token={token} onFinished={operationFinished} />}
      <article className="table-card">
        <div className="table-heading"><div><p className="eyebrow">Disbursement</p><h2>Payment batches</h2></div></div>
        <div className="table-wrap">
          <table>
            <thead><tr><th>Batch</th><th>Period</th><th>Status</th><th>Payable</th><th>Total</th><th></th></tr></thead>
            <tbody>
              {batches.map((batch) => (
                <tr key={batch.id}>
                  <td>#{batch.id}</td>
                  <td>{batch.period}</td>
                  <td><StatusPill value={batch.status} /></td>
                  <td>{batch.payable_count}/{batch.item_count}</td>
                  <td>{formatMoney(batch.total_minor, batch.currency)}</td>
                  <td>
                    <button className="page-button" type="button" onClick={() => void openBatch(batch.id)}>Inspect</button>
                    {canPay && <button className="page-button" type="button" onClick={() => void downloadBatch(batch)}>Bank CSV</button>}
                  </td>
                </tr>
              ))}
              {batches.length === 0 && <tr><td colSpan={6} className="table-message">Create a batch from a locked payroll run.</td></tr>}
            </tbody>
          </table>
        </div>
      </article>
      {selected && (
        <article className="table-card">
          <div className="table-heading">
            <div><p className="eyebrow">Batch #{selected.id}</p><h2>Bank file preview</h2></div>
            {canPay && selected.status === 'exported' && (
              <div className="directory-actions">
                <label className="search-label">Bank reference
                  <input value={paymentReference} maxLength={100} onChange={(event) => setPaymentReference(event.target.value)} />
                </label>
                <button className="primary" type="button" disabled={busy || operationActive || selected.payable_count === 0} onClick={() => void markPaid()}>{busy ? 'Queueing…' : 'Confirm payment'}</button>
              </div>
            )}
          </div>
          <div className="table-wrap">
            <table>
              <thead><tr><th>Employee</th><th>Account</th><th>IFSC</th><th>Amount</th><th>Status</th></tr></thead>
              <tbody>
                {(selected.items || []).map((item) => (
                  <tr key={item.id}>
                    <td>{item.employee_number}<div className="muted">{item.employee_name}</div></td>
                    <td>{item.account_number_masked || '—'}</td>
                    <td>{item.ifsc || '—'}</td>
                    <td>{formatMoney(item.amount_minor, selected.currency)}</td>
                    <td><StatusPill value={item.status} /></td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </article>
      )}
    </>
  )
}
