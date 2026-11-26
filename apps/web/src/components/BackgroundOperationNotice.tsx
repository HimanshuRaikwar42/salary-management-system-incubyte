import { useEffect, useRef, useState } from 'react'
import { api } from '../lib/api'
import type { BackgroundOperation } from '../types'

export function BackgroundOperationNotice({
  operationId,
  token,
  onFinished,
}: {
  operationId: number
  token: string
  onFinished: (operation: BackgroundOperation) => void
}) {
  const [operationState, setOperationState] = useState<{ id: number; operation: BackgroundOperation } | null>(null)
  const [requestErrorState, setRequestErrorState] = useState<{ id: number; error: string } | null>(null)
  const notifiedRef = useRef(false)
  const operation = operationState?.id === operationId ? operationState.operation : null
  const requestError = requestErrorState?.id === operationId ? requestErrorState.error : null
  const operationLabel: Record<string, string> = {
    prepare_payroll: 'Payroll preparation',
    recalculate_payroll: 'Payroll recalculation',
    lock_payroll: 'Payroll locking and payslip generation',
    create_payment_batch: 'Payment batch creation',
    mark_payment_batch_paid: 'Payment settlement',
    import_attendance: 'Attendance import',
  }

  useEffect(() => {
    let active = true
    let timer: number | undefined
    notifiedRef.current = false

    async function poll() {
      try {
        const result = await api<BackgroundOperation>(`/background_operations/${operationId}`, token)
        if (!active) return
        setOperationState({ id: operationId, operation: result })
        setRequestErrorState(null)
        if (result.status === 'completed' || result.status === 'failed') {
          if (!notifiedRef.current) {
            notifiedRef.current = true
            onFinished(result)
          }
          return
        }
      } catch (caught) {
        if (!active) return
        setRequestErrorState({
          id: operationId,
          error: caught instanceof Error ? caught.message : 'Could not check operation status',
        })
      }
      if (active) timer = window.setTimeout(() => void poll(), 1500)
    }

    void poll()
    return () => {
      active = false
      if (timer !== undefined) window.clearTimeout(timer)
    }
  }, [operationId, token, onFinished])

  if (operation?.status === 'failed') {
    return <div className="error" role="alert">{operation.error_message || 'The background operation failed.'}</div>
  }
  if (operation?.status === 'completed') {
    return <div className="success" role="status">{operationLabel[operation.operation_type] || 'Operation'} completed successfully.</div>
  }
  return (
    <div className="operation-notice" role="status" aria-live="polite">
      <span className="operation-spinner" aria-hidden="true" />
      <span>{operationLabel[operation?.operation_type || ''] || 'Background operation'} · {operation?.status === 'running' ? 'in progress…' : 'queued and waiting to start…'}</span>
      {requestError && <span className="muted">Could not refresh status: {requestError}</span>}
    </div>
  )
}
