import { useEffect, useState, type FormEvent } from 'react'
import { Link, useNavigate, useParams } from 'react-router-dom'
import { api } from '../lib/api'
import { useAuth } from '../lib/auth'
import type { Employee } from '../types'

type EmployeeForm = {
  employee_number: string
  first_name: string
  last_name: string
  email: string
  employment_status: string
  joining_date: string
  confirmation_date: string
  separation_date: string
  manager_id: string
  country_code: string
  phone: string
  date_of_birth: string
  gender: string
  department: string
  designation: string
  employment_type: string
  work_location: string
  address_line1: string
  address_line2: string
  city: string
  state: string
  postal_code: string
}

const blankEmployee = (country: string): EmployeeForm => ({
  employee_number: '',
  first_name: '',
  last_name: '',
  email: '',
  employment_status: 'active',
  joining_date: '',
  confirmation_date: '',
  separation_date: '',
  manager_id: '',
  country_code: country,
  phone: '',
  date_of_birth: '',
  gender: '',
  department: '',
  designation: '',
  employment_type: 'full_time',
  work_location: '',
  address_line1: '',
  address_line2: '',
  city: '',
  state: '',
  postal_code: '',
})

export function EmployeeFormPage({ organizationId, organizationCountry }: { organizationId: number | null; organizationCountry: string }) {
  const { id } = useParams()
  const navigate = useNavigate()
  const { token } = useAuth()
  const [form, setForm] = useState(() => blankEmployee(organizationCountry))
  const [profile, setProfile] = useState({
    pf_applicable: false,
    pf_number: '',
    esic_applicable: false,
    esic_number: '',
    salary_account: false,
    account_name: '',
    encrypted_account_number: '',
    ifsc: '',
    bank_name: '',
    branch_name: '',
    account_phone: '',
  })
  const [loading, setLoading] = useState(Boolean(id))
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    if (!id) setForm((current) => ({ ...current, country_code: organizationCountry }))
  }, [id, organizationCountry])

  useEffect(() => {
    if (!token || !id) return
    api<Employee & { salary_profile?: typeof profile }>(`/employees/${id}`, token)
      .then((employee) => {
        setForm({
          employee_number: employee.employee_number,
          first_name: employee.first_name,
          last_name: employee.last_name,
          email: employee.email,
          employment_status: employee.employment_status,
          joining_date: employee.joining_date || '',
          confirmation_date: employee.confirmation_date || '',
          separation_date: employee.separation_date || '',
          manager_id: employee.manager_id ? String(employee.manager_id) : '',
          country_code: employee.country_code || organizationCountry,
          phone: employee.phone || '',
          date_of_birth: employee.date_of_birth || '',
          gender: employee.gender || '',
          department: employee.department || '',
          designation: employee.designation || '',
          employment_type: employee.employment_type || '',
          work_location: employee.work_location || '',
          address_line1: employee.address_line1 || '',
          address_line2: employee.address_line2 || '',
          city: employee.city || '',
          state: employee.state || '',
          postal_code: employee.postal_code || '',
        })
        if (employee.salary_profile) {
          setProfile((current) => ({ ...current, ...employee.salary_profile, encrypted_account_number: '' }))
        }
      })
      .catch((caught) => setError(caught instanceof Error ? caught.message : 'Could not load employee'))
      .finally(() => setLoading(false))
  }, [token, id, organizationCountry])

  async function save(event: FormEvent) {
    event.preventDefault()
    if (!token || !organizationId || busy) return
    setBusy(true)
    try {
      const salaryProfile = Object.fromEntries(
        Object.entries(profile).filter(([key, value]) => key !== 'encrypted_account_number' || (typeof value === 'string' && value.trim() !== '')),
      )
      const payload = {
        ...form,
        organization_id: organizationId,
        manager_id: form.manager_id || null,
        joining_date: form.joining_date || null,
        confirmation_date: form.confirmation_date || null,
        separation_date: form.separation_date || null,
        date_of_birth: form.date_of_birth || null,
        salary_profile: salaryProfile,
      }
      const employee = await api<Employee>(id ? `/employees/${id}` : '/employees', token, {
        method: id ? 'PATCH' : 'POST',
        body: JSON.stringify(payload),
      })
      navigate(`/employees/${employee.id}`)
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not save employee')
    } finally {
      setBusy(false)
    }
  }

  function field(key: keyof EmployeeForm, label: string, type = 'text', required = false, min?: string) {
    return <label key={key}>{label}<input required={required} min={min} type={type} value={form[key]} onChange={(event) => setForm({ ...form, [key]: event.target.value })} /></label>
  }

  if (loading) return <p>Loading employee…</p>

  return (
    <>
      {error && <div className="error" role="alert">{error}</div>}
      <article className="table-card form-card">
        <div className="table-heading"><div><p className="eyebrow">Employee record</p><h2>{id ? 'Edit employee' : 'Add employee'}</h2></div><Link to="/employees">Back to directory</Link></div>
        <form className="stack-form" onSubmit={(event) => void save(event)}>
          <div className="form-grid">
            {field('employee_number', 'Employee number', 'text', true)}
            {field('first_name', 'First name', 'text', true)}
            {field('last_name', 'Last name', 'text', true)}
            {field('email', 'Work email', 'email', true)}
            {field('phone', 'Phone', 'tel')}
            <label>Payroll country code<input required type="text" maxLength={2} pattern="[A-Za-z]{2}" title="Enter a two-letter country code" value={form.country_code} onChange={(event) => setForm({ ...form, country_code: event.target.value.toUpperCase() })} /></label>
            {field('date_of_birth', 'Date of birth', 'date')}
            <label>Gender<select value={form.gender} onChange={(event) => setForm({ ...form, gender: event.target.value })}><option value="">Not specified</option><option value="female">Female</option><option value="male">Male</option><option value="non_binary">Non-binary</option><option value="prefer_not_to_say">Prefer not to say</option></select></label>
            {field('department', 'Department')}
            {field('designation', 'Designation')}
            <label>Employment type<select value={form.employment_type} onChange={(event) => setForm({ ...form, employment_type: event.target.value })}><option value="">Not specified</option><option value="full_time">Full-time</option><option value="part_time">Part-time</option><option value="contract">Contract</option><option value="intern">Intern</option></select></label>
            <label>Employment status<select value={form.employment_status} onChange={(event) => setForm({ ...form, employment_status: event.target.value })}><option value="active">Active</option><option value="on_leave">On leave</option><option value="suspended">Suspended</option><option value="separated">Separated</option></select></label>
            {field('joining_date', 'Joining date', 'date')}
            {field('confirmation_date', 'Confirmation date', 'date', false, form.joining_date || undefined)}
            {field('separation_date', 'Separation date', 'date', false, form.joining_date || undefined)}
            {field('manager_id', 'Manager employee ID', 'number')}
            {field('work_location', 'Work location')}
            {field('address_line1', 'Address')}
            {field('address_line2', 'Address line 2')}
            {field('city', 'City')}
            {field('state', 'State / province')}
            {field('postal_code', 'Postal code')}
          </div>
          <h3>Payroll and bank profile</h3>
          <div className="form-grid">
            <label className="checkbox"><input type="checkbox" checked={profile.pf_applicable} onChange={(event) => setProfile({ ...profile, pf_applicable: event.target.checked })} /> PF applicable</label>
            <label>PF number<input value={profile.pf_number} onChange={(event) => setProfile({ ...profile, pf_number: event.target.value })} /></label>
            <label className="checkbox"><input type="checkbox" checked={profile.esic_applicable} onChange={(event) => setProfile({ ...profile, esic_applicable: event.target.checked })} /> ESIC applicable</label>
            <label>ESIC number<input value={profile.esic_number} onChange={(event) => setProfile({ ...profile, esic_number: event.target.value })} /></label>
            <label className="checkbox"><input type="checkbox" checked={profile.salary_account} onChange={(event) => setProfile({ ...profile, salary_account: event.target.checked })} /> Salary bank account</label>
            <label>Account holder<input value={profile.account_name} onChange={(event) => setProfile({ ...profile, account_name: event.target.value })} /></label>
            <label>Account number<input type="password" autoComplete="new-password" value={profile.encrypted_account_number} placeholder={id ? 'Leave blank to keep saved account' : ''} onChange={(event) => setProfile({ ...profile, encrypted_account_number: event.target.value })} /></label>
            <label>IFSC / bank routing code<input value={profile.ifsc} onChange={(event) => setProfile({ ...profile, ifsc: event.target.value })} /></label>
            <label>Bank name<input value={profile.bank_name} onChange={(event) => setProfile({ ...profile, bank_name: event.target.value })} /></label>
            <label>Branch name<input value={profile.branch_name} onChange={(event) => setProfile({ ...profile, branch_name: event.target.value })} /></label>
            <label>Bank contact phone<input value={profile.account_phone} onChange={(event) => setProfile({ ...profile, account_phone: event.target.value })} /></label>
          </div>
          <p className="muted">Bank account numbers are encrypted at rest and shown masked in the employee profile. Add salary structure details in Salary structures after creating the employee.</p>
          <div className="directory-actions"><button className="primary" type="submit" disabled={busy}>{busy ? 'Saving…' : id ? 'Save employee' : 'Create employee'}</button><Link to="/employees">Cancel</Link></div>
        </form>
      </article>
    </>
  )
}
