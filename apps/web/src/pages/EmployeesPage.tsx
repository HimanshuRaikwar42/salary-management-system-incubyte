import { useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { api } from '../lib/api'
import { useAuth } from '../lib/auth'
import { StatusPill } from '../components/StatusPill'
import type { Employee, PageMeta } from '../types'

export function EmployeesPage({ organizationId }: { organizationId: number | null }) {
  const { token, user } = useAuth()
  const [employees, setEmployees] = useState<Employee[]>([])
  const [meta, setMeta] = useState<PageMeta>({ page: 1, per_page: 25, total: 0, total_pages: 0 })
  const [page, setPage] = useState(1)
  const [searchInput, setSearchInput] = useState('')
  const [search, setSearch] = useState('')
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    const timer = window.setTimeout(() => {
      setSearch(searchInput.trim())
      setPage(1)
    }, 250)
    return () => window.clearTimeout(timer)
  }, [searchInput])

  useEffect(() => {
    if (!token || !organizationId) return
    const query = new URLSearchParams({ organization_id: String(organizationId), page: String(page), per_page: '25' })
    if (search) query.set('search', search)
    setLoading(true)
    api<{ data: Employee[]; meta: PageMeta }>(`/employees?${query}`, token)
      .then((result) => {
        setEmployees(result.data)
        setMeta(result.meta)
        setError(null)
      })
      .catch((caught) => setError(caught instanceof Error ? caught.message : 'Could not load employees'))
      .finally(() => setLoading(false))
  }, [token, organizationId, page, search])

  return (
    <article className="table-card">
      <div className="table-heading">
        <div><p className="eyebrow">Directory</p><h2>Employees</h2></div>
        <div className="directory-actions">
          <input value={searchInput} onChange={(event) => setSearchInput(event.target.value)} placeholder="Search employees" type="search" />
          {(user?.role === 'hr' || user?.role === 'admin' || user?.role === 'super_admin') && <Link className="primary" to="/employees/new">Add employee</Link>}
        </div>
      </div>
      {error && <div className="error inset" role="alert">{error}</div>}
      <div className="table-wrap">
        <table>
          <thead><tr><th>Employee</th><th>Number</th><th>Status</th><th>Email</th></tr></thead>
          <tbody>
            {loading && <tr><td colSpan={4} className="table-message">Loading employees…</td></tr>}
            {!loading && employees.map((employee) => (
              <tr key={employee.id}><td><Link to={`/employees/${employee.id}`}>{employee.name}</Link></td><td>{employee.employee_number}</td><td><StatusPill value={employee.employment_status} /></td><td>{employee.email}</td></tr>
            ))}
          </tbody>
        </table>
      </div>
      <div className="pagination">
        <div>Showing page {meta.page} of {meta.total_pages} · {meta.total.toLocaleString()} people</div>
        <div className="pagination-controls">
          <button className="page-button" type="button" disabled={page <= 1} onClick={() => setPage((current) => current - 1)}>Previous</button>
          <button className="page-button" type="button" disabled={page >= meta.total_pages} onClick={() => setPage((current) => current + 1)}>Next</button>
        </div>
      </div>
    </article>
  )
}
