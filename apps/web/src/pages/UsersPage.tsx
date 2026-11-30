import { useCallback, useEffect, useState, type FormEvent } from 'react'
import { api } from '../lib/api'
import { useAuth } from '../lib/auth'
import { Pagination } from '../components/Pagination'
import type { Employee, ManagedUser, PageMeta, Paginated } from '../types'

export function UsersPage({ organizationId }: { organizationId: number | null }) {
  const { token, user } = useAuth()
  const [users, setUsers] = useState<ManagedUser[]>([])
  const [page, setPage] = useState(1)
  const [meta, setMeta] = useState<PageMeta>({ page: 1, per_page: 25, total: 0, total_pages: 0 })
  const [employees, setEmployees] = useState<Employee[]>([])
  const [employeeMeta, setEmployeeMeta] = useState<PageMeta>({ page: 1, per_page: 25, total: 0, total_pages: 0 })
  const [employeePage, setEmployeePage] = useState(1)
  const [employeeSearch, setEmployeeSearch] = useState('')
  const [employeeId, setEmployeeId] = useState<number | null>(null)
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [role, setRole] = useState<'admin' | 'hr' | 'employee'>('hr')
  const [editingUserId, setEditingUserId] = useState<number | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [notice, setNotice] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)
  const isSuperAdmin = user?.role === 'super_admin'

  const load = useCallback(async (requestedPage = page) => {
    if (!token || (!isSuperAdmin && !organizationId)) {
      setUsers([])
      setMeta({ page: 1, per_page: 25, total: 0, total_pages: 0 })
      return
    }
    const query = new URLSearchParams({ page: String(requestedPage), per_page: '25' })
    if (isSuperAdmin && organizationId) query.set('organization_id', String(organizationId))
    const result = await api<Paginated<ManagedUser>>(`/users?${query}`, token)
    setUsers(result.data)
    setMeta(result.meta)
  }, [token, isSuperAdmin, organizationId, page])

  const loadEmployees = useCallback(async () => {
    if (!token || !organizationId || role !== 'employee') {
      setEmployees([])
      setEmployeeMeta({ page: 1, per_page: 25, total: 0, total_pages: 0 })
      return
    }
    const query = new URLSearchParams({
      organization_id: String(organizationId),
      employment_status: 'active',
      page: String(employeePage),
      per_page: '25',
      search: employeeSearch,
    })
    const result = await api<Paginated<Employee>>(
      `/employees?${query}`,
      token,
    )
    setEmployees(result.data)
    setEmployeeMeta(result.meta)
  }, [token, organizationId, role, employeeSearch, employeePage])

  useEffect(() => {
    load().catch((caught) => setError(caught instanceof Error ? caught.message : 'Could not load users'))
  }, [load])

  useEffect(() => {
    loadEmployees().catch((caught) => setError(caught instanceof Error ? caught.message : 'Could not load employees'))
  }, [loadEmployees])

  async function createUser(event: FormEvent) {
    event.preventDefault()
    if (!token || !organizationId || busy) return
    setBusy(true)
    try {
      const payload: { organization_id?: number; employee_id?: number; email: string; password?: string; role?: string } = { email: email.trim() }
      if (editingUserId) {
        if (password) payload.password = password
        if (isSuperAdmin) {
          payload.organization_id = organizationId
          payload.role = role
          if (role === 'employee' && employeeId) payload.employee_id = employeeId
        }
      } else {
        payload.organization_id = organizationId
        payload.password = password
        payload.role = role
        if (role === 'employee' && employeeId) payload.employee_id = employeeId
      }
      await api(editingUserId ? `/users/${editingUserId}` : '/users', token, {
        method: editingUserId ? 'PATCH' : 'POST',
        body: JSON.stringify(payload),
      })
      const savedEmail = email.trim()
      setEmail('')
      setPassword('')
      setRole('hr')
      setEmployeeId(null)
      setEmployeeSearch('')
      setEditingUserId(null)
      setError(null)
      setNotice(editingUserId ? `Updated ${savedEmail}.` : `Account created for ${savedEmail}. Share the initial password securely.`)
      await load()
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not create user')
    } finally {
      setBusy(false)
    }
  }

  function editUser(record: ManagedUser) {
    setEditingUserId(record.id)
    setEmail(record.email)
    setPassword('')
    setRole(record.role === 'admin' ? 'admin' : record.role === 'employee' ? 'employee' : 'hr')
    setEmployeeId(record.employee_id || null)
    setEmployeeSearch(record.employee_number || record.employee_name || '')
    setNotice(null)
  }

  async function setActive(record: ManagedUser, active: boolean) {
    if (!token || busy) return
    setBusy(true)
    try {
      if (active) {
        await api(`/users/${record.id}`, token, { method: 'PATCH', body: JSON.stringify({ active: true }) })
      } else {
        await api(`/users/${record.id}`, token, { method: 'DELETE' })
      }
      setError(null)
      await load()
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not update user')
    } finally {
      setBusy(false)
    }
  }

  return (
    <>
      {error && <div className="error" role="alert">{error}</div>}
      {notice && <div className="success" role="status">{notice}</div>}
      <article className="table-card form-card">
        <div className="table-heading"><div><p className="eyebrow">Access management</p><h2>{editingUserId ? 'Edit organization user' : 'Add organization user'}</h2></div></div>
        {!organizationId && <p className="muted">Select an active organization to provision its users.</p>}
        <form className="stack-form" onSubmit={(event) => void createUser(event)}>
          <div className="form-grid">
            <label>Email<input required type="email" value={email} onChange={(event) => setEmail(event.target.value)} /></label>
            <label>{editingUserId ? 'New password (optional)' : 'Initial password'}<input required={!editingUserId} minLength={8} type="password" value={password} onChange={(event) => setPassword(event.target.value)} /></label>
            <label>Role<select disabled={Boolean(editingUserId && !isSuperAdmin)} value={role} onChange={(event) => { setRole(event.target.value as 'admin' | 'hr' | 'employee'); setEmployeeId(null) }}>
              {isSuperAdmin && <option value="admin">Admin</option>}
              <option value="hr">HR</option>
              <option value="employee">Employee</option>
            </select></label>
            {role === 'employee' && <>
              <label>Find employee<input type="search" value={employeeSearch} onChange={(event) => { setEmployeeSearch(event.target.value); setEmployeePage(1) }} placeholder="Name or employee number" /></label>
              <label>Employee record<select required value={employeeId ?? ''} onChange={(event) => {
                const selectedId = Number(event.target.value)
                setEmployeeId(selectedId || null)
                const selectedEmployee = employees.find((employee) => employee.id === selectedId)
                if (selectedEmployee) setEmail(selectedEmployee.email)
              }}>
                <option value="">Select an active employee</option>
                {employees.map((employee) => <option key={employee.id} value={employee.id}>{employee.employee_number} · {employee.name} · {employee.country_code}</option>)}
              </select></label>
              <Pagination meta={employeeMeta} onPageChange={setEmployeePage} />
            </>}
          </div>
          <p className="muted">Admins can provision HR and employee accounts within their organization. Only Super Admin can provision organization Admins. Employee accounts can submit attendance only for their linked employee record.</p>
          <div className="directory-actions"><button className="primary" type="submit" disabled={busy || !organizationId || (role === 'employee' && !employeeId)}>{busy ? 'Saving…' : editingUserId ? 'Save account' : 'Create account'}</button>{editingUserId && <button className="page-button" type="button" onClick={() => { setEditingUserId(null); setEmail(''); setPassword(''); setRole('hr'); setEmployeeId(null); setEmployeeSearch('') }}>Cancel</button>}</div>
        </form>
      </article>
      <article className="table-card">
        <div className="table-heading"><div><p className="eyebrow">Organization access</p><h2>Users</h2></div></div>
        <div className="table-wrap">
          <table>
            <thead><tr><th>Email</th><th>Employee</th><th>Organization</th><th>Role</th><th>Status</th><th></th></tr></thead>
            <tbody>
              {users.map((record) => (
                <tr key={record.id}>
                  <td>{record.email}</td><td>{record.employee_name ? `${record.employee_number} · ${record.employee_name}` : '—'}</td><td>{record.organization_name || 'All organizations'}</td><td>{record.role.replaceAll('_', ' ')}</td><td>{record.active ? 'Active' : 'Inactive'}</td>
                  <td className="directory-actions">{record.role !== 'super_admin' && <>{(isSuperAdmin || record.role === 'hr') && <button className="page-button" type="button" disabled={busy} onClick={() => editUser(record)}>Edit</button>}{record.id !== user?.id && <button className="page-button" type="button" disabled={busy} onClick={() => void setActive(record, !record.active)}>{record.active ? 'Deactivate' : 'Reactivate'}</button>}</>}</td>
                </tr>
              ))}
              {users.length === 0 && <tr><td colSpan={6} className="table-message">No users found for this organization.</td></tr>}
            </tbody>
          </table>
        </div>
        <Pagination meta={meta} onPageChange={(requestedPage) => { setPage(requestedPage); void load(requestedPage) }} />
      </article>
    </>
  )
}
