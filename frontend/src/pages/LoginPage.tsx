import { useState } from 'react'
import type { FormEvent } from 'react'
import { useAuth } from '../lib/auth'

export function LoginPage() {
  const { login } = useAuth()
  const [email, setEmail] = useState('hr@example.com')
  const [password, setPassword] = useState('Password123!')
  const [error, setError] = useState<string | null>(null)
  const [loggingIn, setLoggingIn] = useState(false)

  async function onSubmit(event: FormEvent) {
    event.preventDefault()
    setLoggingIn(true)
    setError(null)
    try {
      await login(email, password)
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Login failed')
    } finally {
      setLoggingIn(false)
    }
  }

  return (
    <main className="login-shell">
      <form className="login-card" onSubmit={(event) => void onSubmit(event)}>
        <div className="brand login-brand"><span>PP</span><strong>Payroll Platform</strong></div>
        <p className="eyebrow">Secure sign in</p>
        <h1>Welcome back</h1>
        {error && <div className="error" role="alert">{error}</div>}
        <label>Email<input type="email" value={email} onChange={(event) => setEmail(event.target.value)} required /></label>
        <label>Password<input type="password" value={password} onChange={(event) => setPassword(event.target.value)} required /></label>
        <button className="primary login-button" type="submit" disabled={loggingIn}>{loggingIn ? 'Signing in…' : 'Sign in'}</button>
        <small>Demo accounts: superadmin, admin, or hr@example.com</small>
      </form>
    </main>
  )
}
