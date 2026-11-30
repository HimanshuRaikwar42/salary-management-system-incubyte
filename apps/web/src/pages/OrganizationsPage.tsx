import { useCallback, useEffect, useState, type FormEvent } from 'react'
import { api } from '../lib/api'
import { useAuth } from '../lib/auth'
import { Pagination } from '../components/Pagination'
import type { Organization, PageMeta, Paginated } from '../types'

const blankOrganization: Omit<Organization, 'id'> = {
  name: '',
  legal_name: '',
  country_code: '',
  default_currency: '',
  timezone: 'UTC',
  status: 'active',
  address_line1: '',
  address_line2: '',
  city: '',
  state: '',
  postal_code: '',
  phone: '',
  email: '',
  website: '',
}

export function OrganizationsPage({ onCreated }: { onCreated: (id: number) => void }) {
  const { token } = useAuth()
  const [organizations, setOrganizations] = useState<Organization[]>([])
  const [page, setPage] = useState(1)
  const [meta, setMeta] = useState<PageMeta>({ page: 1, per_page: 25, total: 0, total_pages: 0 })
  const [form, setForm] = useState({ ...blankOrganization })
  const [editingId, setEditingId] = useState<number | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)

  const load = useCallback(async (requestedPage = page) => {
    if (!token) return
    const result = await api<Paginated<Organization>>(`/organizations?include_archived=true&page=${requestedPage}&per_page=25`, token)
    setOrganizations(result.data)
    setMeta(result.meta)
  }, [token, page])

  useEffect(() => {
    load().catch((caught) => setError(caught instanceof Error ? caught.message : 'Could not load organizations'))
  }, [load])

  async function save(event: FormEvent) {
    event.preventDefault()
    if (!token || busy) return
    setBusy(true)
    try {
      const saved = await api<Organization>(editingId ? `/organizations/${editingId}` : '/organizations', token, {
        method: editingId ? 'PATCH' : 'POST',
        body: JSON.stringify({ ...form, country_code: form.country_code?.toUpperCase(), default_currency: form.default_currency?.toUpperCase() }),
      })
      setForm({ ...blankOrganization })
      setEditingId(null)
      setError(null)
      await load()
      if (!editingId) onCreated(saved.id)
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not save organization')
    } finally {
      setBusy(false)
    }
  }

  async function changeStatus(organization: Organization, status: 'active' | 'archived') {
    if (!token || busy) return
    setBusy(true)
    try {
      await api(`/organizations/${organization.id}`, token, { method: 'PATCH', body: JSON.stringify({ status }) })
      await load()
      setError(null)
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not update organization')
    } finally {
      setBusy(false)
    }
  }

  function edit(organization: Organization) {
    setEditingId(organization.id)
    setForm({ ...blankOrganization, ...organization })
  }

  return (
    <>
      {error && <div className="error" role="alert">{error}</div>}
      <article className="table-card form-card">
        <div className="table-heading"><div><p className="eyebrow">Tenant administration</p><h2>{editingId ? 'Edit organization' : 'Add organization'}</h2></div></div>
        <form className="stack-form" onSubmit={(event) => void save(event)}>
          <div className="form-grid">
            <label>Organization name<input required value={form.name} onChange={(event) => setForm({ ...form, name: event.target.value })} /></label>
            <label>Legal name<input value={form.legal_name || ''} onChange={(event) => setForm({ ...form, legal_name: event.target.value })} /></label>
            <label>Country code<input required minLength={2} maxLength={2} value={form.country_code} onChange={(event) => setForm({ ...form, country_code: event.target.value.toUpperCase() })} /></label>
            <label>Default currency<input required minLength={3} maxLength={3} value={form.default_currency} onChange={(event) => setForm({ ...form, default_currency: event.target.value.toUpperCase() })} /></label>
            <label>Timezone<input value={form.timezone || ''} onChange={(event) => setForm({ ...form, timezone: event.target.value })} /></label>
            <label>Contact email<input type="email" value={form.email || ''} onChange={(event) => setForm({ ...form, email: event.target.value })} /></label>
            <label>Phone<input value={form.phone || ''} onChange={(event) => setForm({ ...form, phone: event.target.value })} /></label>
            <label>Website<input type="url" value={form.website || ''} onChange={(event) => setForm({ ...form, website: event.target.value })} /></label>
            <label>Address<input value={form.address_line1 || ''} onChange={(event) => setForm({ ...form, address_line1: event.target.value })} /></label>
            <label>Address line 2<input value={form.address_line2 || ''} onChange={(event) => setForm({ ...form, address_line2: event.target.value })} /></label>
            <label>City<input value={form.city || ''} onChange={(event) => setForm({ ...form, city: event.target.value })} /></label>
            <label>State / province<input value={form.state || ''} onChange={(event) => setForm({ ...form, state: event.target.value })} /></label>
            <label>Postal code<input value={form.postal_code || ''} onChange={(event) => setForm({ ...form, postal_code: event.target.value })} /></label>
          </div>
          <div className="directory-actions">
            <button className="primary" type="submit" disabled={busy}>{busy ? 'Saving…' : editingId ? 'Save organization' : 'Create organization'}</button>
            {editingId && <button className="page-button" type="button" onClick={() => { setEditingId(null); setForm({ ...blankOrganization }) }}>Cancel</button>}
          </div>
        </form>
      </article>
      <article className="table-card">
        <div className="table-heading"><div><p className="eyebrow">Tenants</p><h2>Organizations</h2></div></div>
        <div className="table-wrap">
          <table>
            <thead><tr><th>Organization</th><th>Country</th><th>Currency</th><th>Status</th><th>Contact</th><th></th></tr></thead>
            <tbody>
              {organizations.map((organization) => (
                <tr key={organization.id}>
                  <td>{organization.name}<div className="muted">{organization.legal_name}</div></td>
                  <td>{organization.country_code}</td>
                  <td>{organization.default_currency}</td>
                  <td>{organization.status}</td>
                  <td>{organization.email || '—'}</td>
                  <td className="directory-actions">
                    <button className="page-button" type="button" onClick={() => edit(organization)}>Edit</button>
                    {organization.status === 'archived'
                      ? <button className="page-button" type="button" disabled={busy} onClick={() => void changeStatus(organization, 'active')}>Restore</button>
                      : <button className="page-button" type="button" disabled={busy} onClick={() => void changeStatus(organization, 'archived')}>Archive</button>}
                  </td>
                </tr>
              ))}
              {organizations.length === 0 && <tr><td colSpan={6} className="table-message">No organizations found.</td></tr>}
            </tbody>
          </table>
        </div>
        <Pagination meta={meta} onPageChange={(requestedPage) => { setPage(requestedPage); void load(requestedPage) }} />
      </article>
    </>
  )
}
