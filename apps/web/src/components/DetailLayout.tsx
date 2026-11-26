import type { ReactNode } from 'react'

export function DetailPage({ children }: { children: ReactNode }) {
  return <div className="detail-page">{children}</div>
}

export function DetailHero({
  eyebrow,
  title,
  subtitle,
  status,
  actions,
}: {
  eyebrow: string
  title: string
  subtitle?: ReactNode
  status?: ReactNode
  actions?: ReactNode
}) {
  return (
    <section className="detail-hero">
      <div className="detail-hero-copy">
        <p className="eyebrow">{eyebrow}</p>
        <h2>{title}</h2>
        {subtitle && <div className="detail-hero-subtitle">{subtitle}</div>}
      </div>
      {(status || actions) && (
        <div className="detail-hero-actions">
          {status}
          {actions}
        </div>
      )}
    </section>
  )
}

export function DetailSection({
  eyebrow,
  title,
  actions,
  children,
}: {
  eyebrow: string
  title: string
  actions?: ReactNode
  children: ReactNode
}) {
  return (
    <section className="detail-section">
      <div className="detail-section-heading">
        <div><p className="eyebrow">{eyebrow}</p><h3>{title}</h3></div>
        {actions && <div className="detail-section-actions">{actions}</div>}
      </div>
      <div className="detail-section-content">{children}</div>
    </section>
  )
}

export function DetailField({ label, children }: { label: string; children: ReactNode }) {
  return <div className="detail-field"><span>{label}</span><strong>{children || '—'}</strong></div>
}

export function DetailMetrics({ children }: { children: ReactNode }) {
  return <div className="detail-metrics">{children}</div>
}

export function DetailMetric({ label, value, note }: { label: string; value: ReactNode; note?: string }) {
  return (
    <div className="detail-metric">
      <span>{label}</span>
      <strong>{value}</strong>
      {note && <small>{note}</small>}
    </div>
  )
}
