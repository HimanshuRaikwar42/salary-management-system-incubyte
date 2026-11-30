import { useEffect, useState } from 'react'
import { api } from '../lib/api'
import { useAuth } from '../lib/auth'
import type { AuditEvent, PageMeta } from '../types'

export function AuditEventsPage({ organizationId }: { organizationId: number | null }) {
  const { token } = useAuth()
  const [events, setEvents] = useState<AuditEvent[]>([])
  const [action, setAction] = useState('')
  const [page, setPage] = useState(1)
  const [meta, setMeta] = useState<PageMeta>({ page: 1, per_page: 25, total: 0, total_pages: 0 })
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    if (!token || !organizationId) return
    const query = new URLSearchParams({ organization_id: String(organizationId), page: String(page), per_page: '25' })
    if (action) query.set('event_action', action)
    api<{ data: AuditEvent[]; meta: PageMeta }>(`/audit_events?${query}`, token)
      .then((result) => {
        setEvents(result.data)
        setMeta(result.meta)
        setError(null)
      })
      .catch((caught) => setError(caught instanceof Error ? caught.message : 'Could not load audit events'))
  }, [token, organizationId, action, page])

  return (
    <article className="table-card">
      <div className="table-heading">
        <div><p className="eyebrow">Compliance</p><h2>Audit trail</h2></div>
        <input value={action} onChange={(event) => { setAction(event.target.value); setPage(1) }} placeholder="Filter by action, e.g. payroll_run.locked" />
      </div>
      {error && <div className="error inset" role="alert">{error}</div>}
      <div className="table-wrap">
        <table>
          <thead><tr><th>When</th><th>Action</th><th>Actor</th><th>Subject</th><th>Metadata</th></tr></thead>
          <tbody>
            {events.map((event) => (
              <tr key={event.id}>
                <td>{new Date(event.created_at).toLocaleString()}</td>
                <td>{event.action}</td>
                <td>{event.actor_email || 'system'}</td>
                <td>{event.subject_type ? `${event.subject_type} #${event.subject_id}` : '—'}</td>
                <td className="muted">{event.metadata ? JSON.stringify(event.metadata) : '—'}</td>
              </tr>
            ))}
            {events.length === 0 && <tr><td colSpan={5} className="table-message">No audit events recorded yet.</td></tr>}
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
  )
}
