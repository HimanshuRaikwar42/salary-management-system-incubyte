import type { PageMeta } from '../types'

export function Pagination({ meta, onPageChange }: { meta: PageMeta; onPageChange: (page: number) => void }) {
  const firstItem = meta.total === 0 ? 0 : (meta.page - 1) * meta.per_page + 1
  const lastItem = Math.min(meta.page * meta.per_page, meta.total)
  const lastPage = Math.max(meta.total_pages, 1)

  return (
    <div className="pagination">
      <span>Showing {firstItem}–{lastItem} of {meta.total}</span>
      <div className="pagination-controls">
        <button className="page-button" type="button" disabled={meta.page <= 1} onClick={() => onPageChange(1)}>First</button>
        <button className="page-button" type="button" disabled={meta.page <= 1} onClick={() => onPageChange(meta.page - 1)}>Previous</button>
        <span className="page-count">Page {meta.page} of {lastPage}</span>
        <button className="page-button" type="button" disabled={meta.page >= meta.total_pages} onClick={() => onPageChange(meta.page + 1)}>Next</button>
        <button className="page-button" type="button" disabled={meta.page >= meta.total_pages} onClick={() => onPageChange(lastPage)}>Last</button>
      </div>
    </div>
  )
}
