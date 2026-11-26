import { useState } from 'react'
import { Link, NavLink, Outlet } from 'react-router-dom'
import { useAuth } from '../lib/auth'
import type { Organization } from '../types'

const links = [
  { to: '/', label: 'Overview', roles: ['hr', 'admin', 'super_admin', 'employee'] },
  { to: '/employees', label: 'Employees', roles: ['hr', 'admin', 'super_admin'] },
  { to: '/users', label: 'User access', roles: ['admin', 'super_admin'] },
  { to: '/organizations', label: 'Organizations', roles: ['super_admin'] },
  { to: '/salary-structures', label: 'Salary structures', roles: ['hr', 'admin', 'super_admin'] },
  { to: '/payroll-runs', label: 'Payroll runs', roles: ['hr', 'admin', 'super_admin'] },
  { to: '/payslips', label: 'Payslips', roles: ['hr', 'admin', 'super_admin'] },
  { to: '/payments', label: 'Payments', roles: ['hr', 'admin', 'super_admin'] },
  { to: '/statutory-policies', label: 'Statutory policy', roles: ['hr', 'admin', 'super_admin'] },
  { to: '/attendance', label: 'Attendance', roles: ['hr', 'admin', 'super_admin', 'employee'] },
  { to: '/audit', label: 'Audit trail', roles: ['admin', 'super_admin'] },
]

export function AppShell({
  organizations,
  selected,
  onSelect,
  organizationName,
}: {
  organizations: Organization[]
  selected: number | null
  onSelect: (id: number) => void
  organizationName?: string
}) {
  const { user, logout } = useAuth()
  const [menuOpen, setMenuOpen] = useState(false)
  const visibleLinks = links.filter((link) => user && link.roles.includes(user.role))
  const workspaceLabel = user?.role === 'super_admin'
    ? 'Super Admin workspace'
    : user?.role === 'admin'
      ? 'Admin workspace'
      : user?.role === 'employee'
        ? 'Employee workspace'
        : 'HR workspace'

  return (
    <main className={`app-shell${menuOpen ? ' nav-open' : ''}`}>
      <aside aria-label="Application sidebar">
        <div className="brand"><span>PP</span><strong>Payroll Platform</strong></div>
        <nav aria-label="Main navigation">
          {visibleLinks.map((link) => (
            <NavLink key={link.to} to={link.to} end={link.to === '/'} onClick={() => setMenuOpen(false)} className={({ isActive }) => isActive ? 'nav-active' : undefined}>
              {link.label}
            </NavLink>
          ))}
        </nav>
      </aside>
      <section className="content">
        <header>
          <button className="mobile-nav-toggle" type="button" aria-expanded={menuOpen} onClick={() => setMenuOpen((open) => !open)}>
            {menuOpen ? 'Close menu' : 'Menu'}
          </button>
          <div>
            <p className="eyebrow">{workspaceLabel}</p>
            <h1>{organizationName || 'Compensation operations'}</h1>
          </div>
          <div className="account-controls">
            {user && <span className="account-role">{user.role.replaceAll('_', ' ')}</span>}
            <button className="logout-button" type="button" onClick={() => void logout()}>Sign out</button>
          </div>
          {user?.role === 'super_admin' && (
            <div className="account-controls">
              <select value={selected ?? ''} onChange={(event) => onSelect(Number(event.target.value))} aria-label="Organization">
                {organizations.map((organization) => <option key={organization.id} value={organization.id}>{organization.name}</option>)}
              </select>
              <Link to="/organizations">Manage organizations</Link>
            </div>
          )}
        </header>
        <Outlet />
      </section>
    </main>
  )
}
