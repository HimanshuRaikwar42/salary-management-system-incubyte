import { useCallback, useEffect, useState } from 'react'
import type { FormEvent } from 'react'
import { api } from '../lib/api'
import { useAuth } from '../lib/auth'
import { StatusPill } from '../components/StatusPill'
import { Pagination } from '../components/Pagination'
import type { PageMeta, Paginated, StatutoryPolicy } from '../types'

const emptyForm = {
  name: 'FY statutory policy',
  country_code: 'IN',
  effective_from: '',
  effective_to: '',
  pf_enabled: true,
  pf_employee_rate: '12',
  pf_employer_rate: '12',
  pf_wage_ceiling: '15000',
  esic_enabled: false,
  esic_employee_rate: '0.75',
  esic_employer_rate: '3.25',
  esic_wage_ceiling: '21000',
  pt_enabled: true,
  pt_amount: '200',
  pt_threshold: '15000',
  tds_enabled: false,
  tds_rate: '0',
  notes: '',
}

export function StatutoryPoliciesPage({ organizationId, organizationCountry = '' }: { organizationId: number | null; organizationCountry?: string }) {
  const { token, user } = useAuth()
  const [policies, setPolicies] = useState<StatutoryPolicy[]>([])
  const [countries, setCountries] = useState<string[]>([])
  const [page, setPage] = useState(1)
  const [meta, setMeta] = useState<PageMeta>({ page: 1, per_page: 25, total: 0, total_pages: 0 })
  const [countryFilter, setCountryFilter] = useState('')
  const [form, setForm] = useState(() => ({ ...emptyForm, effective_from: new Date().toISOString().slice(0, 10) }))
  const [editingId, setEditingId] = useState<number | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)
  const canManage = user?.role === 'admin' || user?.role === 'super_admin'
  const load = useCallback(async (requestedPage = page) => {
    if (!token || !organizationId) {
      setPolicies([])
      setMeta({ page: 1, per_page: 25, total: 0, total_pages: 0 })
      setCountries([])
      return
    }

    const query = new URLSearchParams({ organization_id: String(organizationId), page: String(requestedPage), per_page: '25' })
    if (countryFilter) query.set('country_code', countryFilter)
    const result = await api<Paginated<StatutoryPolicy> & { countries: string[] }>(`/statutory_policies?${query}`, token)
    setPolicies(result.data)
    setMeta(result.meta)
    setCountries(result.countries)
    setError(null)
  }, [token, organizationId, page, countryFilter])

  useEffect(() => {
    load().catch((caught) => setError(caught instanceof Error ? caught.message : 'Could not load policies'))
  }, [load])

  useEffect(() => {
    if (!editingId && organizationCountry) setForm((current) => ({ ...current, country_code: organizationCountry }))
  }, [organizationId, organizationCountry, editingId])

  async function createPolicy(event: FormEvent) {
    event.preventDefault()
    if (!token || !organizationId || busy) return
    setBusy(true)
    try {
      const attributes = {
        name: form.name.trim(),
        country_code: form.country_code.trim().toUpperCase(),
        effective_from: form.effective_from,
        effective_to: form.effective_to || null,
        pf_enabled: form.pf_enabled,
        pf_employee_rate: Number(form.pf_employee_rate),
        pf_employer_rate: Number(form.pf_employer_rate),
        pf_wage_ceiling_minor: Math.round(Number(form.pf_wage_ceiling) * 100),
        esic_enabled: form.esic_enabled,
        esic_employee_rate: Number(form.esic_employee_rate),
        esic_employer_rate: Number(form.esic_employer_rate),
        esic_wage_ceiling_minor: Math.round(Number(form.esic_wage_ceiling) * 100),
        pt_enabled: form.pt_enabled,
        pt_amount_minor: Math.round(Number(form.pt_amount) * 100),
        pt_threshold_minor: Math.round(Number(form.pt_threshold) * 100),
        tds_enabled: form.tds_enabled,
        tds_rate: Number(form.tds_rate),
        notes: form.notes,
      }
      if (editingId) {
        await api(`/statutory_policies/${editingId}`, token, { method: 'PATCH', body: JSON.stringify(attributes) })
      } else {
        await api('/statutory_policies', token, {
          method: 'POST',
          body: JSON.stringify({ organization_id: organizationId, ...attributes }),
        })
      }
      setEditingId(null)
      setForm({ ...emptyForm, country_code: organizationCountry || emptyForm.country_code, effective_from: new Date().toISOString().slice(0, 10) })
      setError(null)
      await load()
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not save policy')
    } finally {
      setBusy(false)
    }
  }

  function editPolicy(policy: StatutoryPolicy) {
    setEditingId(policy.id)
    setForm({
      name: policy.name,
      country_code: policy.country_code,
      effective_from: policy.effective_from,
      effective_to: policy.effective_to || '',
      pf_enabled: policy.pf_enabled,
      pf_employee_rate: policy.pf_employee_rate,
      pf_employer_rate: policy.pf_employer_rate,
      pf_wage_ceiling: (policy.pf_wage_ceiling_minor / 100).toFixed(2),
      esic_enabled: policy.esic_enabled,
      esic_employee_rate: policy.esic_employee_rate,
      esic_employer_rate: policy.esic_employer_rate,
      esic_wage_ceiling: (policy.esic_wage_ceiling_minor / 100).toFixed(2),
      pt_enabled: policy.pt_enabled,
      pt_amount: (policy.pt_amount_minor / 100).toFixed(2),
      pt_threshold: (policy.pt_threshold_minor / 100).toFixed(2),
      tds_enabled: policy.tds_enabled,
      tds_rate: policy.tds_rate,
      notes: policy.notes || '',
    })
  }

  async function activate(id: number) {
    if (!token) return
    setBusy(true)
    try {
      await api(`/statutory_policies/${id}/activate`, token, { method: 'POST' })
      setError(null)
      await load()
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not activate policy')
    } finally {
      setBusy(false)
    }
  }

  async function deactivate(policy: StatutoryPolicy) {
    if (!token || busy) return
    if (!window.confirm(`Deactivate ${policy.name} (${policy.country_code})? It will no longer be selected for payroll calculations.`)) return
    setBusy(true)
    try {
      await api(`/statutory_policies/${policy.id}/deactivate`, token, { method: 'POST' })
      setError(null)
      await load()
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not deactivate policy')
    } finally {
      setBusy(false)
    }
  }

  async function deletePolicy(policy: StatutoryPolicy) {
    if (!token || busy) return
    if (!window.confirm(`Permanently delete ${policy.name} (${policy.country_code})? This cannot be undone. Existing payroll calculation traces will retain their saved values but the policy record will be removed.`)) return
    setBusy(true)
    try {
      await api(`/statutory_policies/${policy.id}`, token, { method: 'DELETE' })
      if (editingId === policy.id) setEditingId(null)
      setError(null)
      await load()
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not delete policy')
    } finally {
      setBusy(false)
    }
  }

  return (
    <>
      {error && <div className="error" role="alert">{error}</div>}
      {canManage && (
        <article className="table-card form-card">
          <div className="table-heading"><div><p className="eyebrow">Jurisdiction</p><h2>{editingId ? 'Edit statutory policy' : 'Configure statutory rates'}</h2><p className="muted">Policies are selected automatically from each employee’s payroll country and the payroll period. Payroll will be held for review if no active country policy applies.</p></div></div>
          <form className="stack-form" onSubmit={(event) => void createPolicy(event)}>
            <div className="form-grid">
              <label>Name<input required value={form.name} onChange={(event) => setForm({ ...form, name: event.target.value })} /></label>
              <label>Country code<input required value={form.country_code} maxLength={2} pattern="[A-Za-z]{2}" title="Enter a two-letter country code" onChange={(event) => setForm({ ...form, country_code: event.target.value.toUpperCase() })} /></label>
              <label>Effective from<input required type="date" value={form.effective_from} onChange={(event) => setForm({ ...form, effective_from: event.target.value })} /></label>
              <label>Effective to<input type="date" min={form.effective_from} value={form.effective_to} onChange={(event) => setForm({ ...form, effective_to: event.target.value })} /></label>
              <label>PF employee rate (%)<input type="number" min="0" max="100" step="0.0001" value={form.pf_employee_rate} onChange={(event) => setForm({ ...form, pf_employee_rate: event.target.value })} /></label>
              <label>PF employer rate (%)<input type="number" min="0" max="100" step="0.0001" value={form.pf_employer_rate} onChange={(event) => setForm({ ...form, pf_employer_rate: event.target.value })} /></label>
              <label>PF wage ceiling<input type="number" min="0" step="0.01" value={form.pf_wage_ceiling} onChange={(event) => setForm({ ...form, pf_wage_ceiling: event.target.value })} /></label>
              <label>ESIC employee rate (%)<input type="number" min="0" max="100" step="0.0001" value={form.esic_employee_rate} onChange={(event) => setForm({ ...form, esic_employee_rate: event.target.value })} /></label>
              <label>ESIC employer rate (%)<input type="number" min="0" max="100" step="0.0001" value={form.esic_employer_rate} onChange={(event) => setForm({ ...form, esic_employer_rate: event.target.value })} /></label>
              <label>ESIC wage ceiling<input type="number" min="0" step="0.01" value={form.esic_wage_ceiling} onChange={(event) => setForm({ ...form, esic_wage_ceiling: event.target.value })} /></label>
              <label>PT amount<input type="number" min="0" step="0.01" value={form.pt_amount} onChange={(event) => setForm({ ...form, pt_amount: event.target.value })} /></label>
              <label>PT gross threshold<input type="number" min="0" step="0.01" value={form.pt_threshold} onChange={(event) => setForm({ ...form, pt_threshold: event.target.value })} /></label>
              <label>TDS rate (%)<input type="number" min="0" max="100" step="0.0001" value={form.tds_rate} onChange={(event) => setForm({ ...form, tds_rate: event.target.value })} /></label>
            </div>
            <label className="checkbox"><input type="checkbox" checked={form.pf_enabled} onChange={(event) => setForm({ ...form, pf_enabled: event.target.checked })} /> Enable PF</label>
            <label className="checkbox"><input type="checkbox" checked={form.esic_enabled} onChange={(event) => setForm({ ...form, esic_enabled: event.target.checked })} /> Enable ESIC</label>
            <label className="checkbox"><input type="checkbox" checked={form.pt_enabled} onChange={(event) => setForm({ ...form, pt_enabled: event.target.checked })} /> Enable professional tax</label>
            <label className="checkbox"><input type="checkbox" checked={form.tds_enabled} onChange={(event) => setForm({ ...form, tds_enabled: event.target.checked })} /> Enable TDS</label>
            <label>Notes<textarea rows={3} value={form.notes} onChange={(event) => setForm({ ...form, notes: event.target.value })} /></label>
            <div className="directory-actions">
              <button className="primary" type="submit" disabled={busy}>{busy ? 'Saving…' : editingId ? 'Save policy changes' : 'Create draft policy'}</button>
              {editingId && <button className="page-button" type="button" disabled={busy} onClick={() => setEditingId(null)}>Cancel</button>}
            </div>
          </form>
        </article>
      )}
      <article className="table-card">
        <div className="table-heading">
          <div><p className="eyebrow">Country-specific versions</p><h2>Statutory policies</h2></div>
          <label>Country filter<select value={countryFilter} onChange={(event) => { setPage(1); setCountryFilter(event.target.value) }}><option value="">All countries</option>{countries.map((country) => <option key={country} value={country}>{country}</option>)}</select></label>
        </div>
        <div className="table-wrap">
          <table>
            <thead><tr><th>Name</th><th>Effective</th><th>PF</th><th>ESIC</th><th>PT / TDS</th><th>Status</th><th></th></tr></thead>
            <tbody>
              {policies.map((policy) => (
                <tr key={policy.id}>
                  <td>{policy.name}<div className="muted">{policy.country_code}</div></td>
                  <td>{policy.effective_from}{policy.effective_to ? ` – ${policy.effective_to}` : ' – Open ended'}</td>
                  <td>{policy.pf_enabled ? `${policy.pf_employee_rate}% / ${policy.pf_employer_rate}%` : 'Off'}</td>
                  <td>{policy.esic_enabled ? `${policy.esic_employee_rate}% / ${policy.esic_employer_rate}%` : 'Off'}</td>
                  <td>{policy.pt_enabled ? `${policy.pt_amount_minor / 100} PT` : 'PT off'} · {policy.tds_enabled ? `${policy.tds_rate}% TDS` : 'TDS off'}</td>
                  <td><StatusPill value={policy.status} /></td>
                  <td className="directory-actions">
                    {canManage && <button className="page-button" type="button" disabled={busy} onClick={() => editPolicy(policy)}>Edit</button>}
                    {canManage && policy.status === 'draft' && <button className="page-button" type="button" disabled={busy} onClick={() => void activate(policy.id)}>Activate</button>}
                    {canManage && policy.status !== 'archived' && <button className="page-button" type="button" disabled={busy} onClick={() => void deactivate(policy)}>Deactivate</button>}
                    {canManage && <button className="page-button" type="button" disabled={busy} onClick={() => void deletePolicy(policy)}>Delete</button>}
                  </td>
                </tr>
              ))}
              {policies.length === 0 && <tr><td colSpan={7} className="table-message">No policies match this country. Add a draft policy before preparing payroll for employees in that country.</td></tr>}
            </tbody>
          </table>
        </div>
        <Pagination meta={meta} onPageChange={(requestedPage) => { setPage(requestedPage); void load(requestedPage) }} />
      </article>
    </>
  )
}
