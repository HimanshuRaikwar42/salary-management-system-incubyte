import { useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { api, download } from '../lib/api'
import { formatMoney } from '../lib/money'
import { useAuth } from '../lib/auth'
import type { PageMeta, Payslip } from '../types'

export function PayslipsPage({ organizationId }: { organizationId: number | null }) {
  const { token } = useAuth()
  const [payslips, setPayslips] = useState<Payslip[]>([])
  const [page, setPage] = useState(1)
  const [meta, setMeta] = useState<PageMeta>({ page: 1, per_page: 25, total: 0, total_pages: 0 })
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    if (!token || !organizationId) return
    api<{ data: Payslip[]; meta: PageMeta }>(`/payslips?organization_id=${organizationId}&page=${page}&per_page=25`, token)
      .then((result) => {
        setPayslips(result.data)
        setMeta(result.meta)
        setError(null)
      })
      .catch((caught) => setError(caught instanceof Error ? caught.message : 'Could not load payslips'))
  }, [token, organizationId, page])

  async function downloadPdf(payslip: Payslip) {
    if (!token) return
    try {
      await download(`/payslips/${payslip.id}/pdf`, token, `payslip-${payslip.employee_number}-${payslip.period}.pdf`)
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not download payslip')
    }
  }

  return (
    <article className="table-card">
      <div className="table-heading"><div><p className="eyebrow">Documents</p><h2>Payslips</h2></div></div>
      {error && <div className="error inset" role="alert">{error}</div>}
      <div className="table-wrap">
        <table>
          <thead><tr><th>Employee</th><th>Period</th><th>Gross</th><th>Net</th><th>Checksum</th><th></th></tr></thead>
          <tbody>
            {payslips.map((payslip) => (
              <tr key={payslip.id}>
                <td><Link to={`/employees/${payslip.employee_id}`}>{payslip.employee_number}<div className="muted">{payslip.employee_name}</div></Link></td>
                <td>{payslip.period}</td>
                <td>{formatMoney(payslip.gross_minor, payslip.currency)}</td>
                <td>{formatMoney(payslip.net_minor, payslip.currency)}</td>
                <td className="muted">{payslip.checksum ? payslip.checksum.slice(0, 12) : 'Generated on download'}</td>
                <td className="directory-actions"><Link className="page-button" to={`/payslips/${payslip.id}`}>Details</Link><button className="page-button" type="button" onClick={() => void downloadPdf(payslip)}>Download PDF</button></td>
              </tr>
            ))}
            {payslips.length === 0 && <tr><td colSpan={6} className="table-message">Payslips appear after a payroll run is locked.</td></tr>}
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
