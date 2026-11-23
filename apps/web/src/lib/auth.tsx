import { createContext, useContext, useEffect, useMemo, useState, type ReactNode } from 'react'
import { API } from './api'
import type { SessionUser } from '../types'

type AuthContextValue = {
  token: string | null
  user: SessionUser | null
  login: (email: string, password: string) => Promise<void>
  logout: () => Promise<void>
}

const AuthContext = createContext<AuthContextValue | undefined>(undefined)

export function AuthProvider({ children }: { children: ReactNode }) {
  const [token, setToken] = useState<string | null>(() => localStorage.getItem('payroll_token'))
  const [user, setUser] = useState<SessionUser | null>(null)

  useEffect(() => {
    if (!token) {
      setUser(null)
      return
    }
    fetch(`${API}/me`, { headers: { Authorization: `Bearer ${token}` } })
      .then((response) => (response.ok ? response.json() : Promise.reject()))
      .then((data: { user: SessionUser }) => setUser(data.user))
      .catch(() => {
        localStorage.removeItem('payroll_token')
        setToken(null)
      })
  }, [token])

  const value = useMemo<AuthContextValue>(() => ({
    token,
    user,
    login: async (email, password) => {
      const response = await fetch(`${API}/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email, password }),
      })
      const data = await response.json()
      if (!response.ok) throw new Error(data.error?.message || 'Login failed')
      localStorage.setItem('payroll_token', data.token)
      setToken(data.token)
      setUser(data.user)
    },
    logout: async () => {
      if (token) await fetch(`${API}/logout`, { method: 'DELETE', headers: { Authorization: `Bearer ${token}` } }).catch(() => undefined)
      localStorage.removeItem('payroll_token')
      setToken(null)
      setUser(null)
    },
  }), [token, user])

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>
}

export function useAuth() {
  const context = useContext(AuthContext)
  if (!context) throw new Error('useAuth must be used within AuthProvider')
  return context
}
