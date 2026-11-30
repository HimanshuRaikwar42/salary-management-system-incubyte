# 7. Roadmap and Future Enhancements

## 7.1 Phase 0 — Discovery and policy validation (2–3 weeks)

- Approve scope and MVP exclusions.
- Map organization/legal-entity/country structure.
- Confirm authoritative leave, attendance, joining, and separation sources.
- Validate every statutory rule and effective date with HR/finance/legal.
- Document source data fields and reconciliation sources.
- Establish migration cutover and rollback criteria.

**Exit criteria:** signed requirements, jurisdiction policy matrix, and data mapping.

## 7.2 Phase 1 — Foundation and 10,000-employee seed (2–3 weeks)

- Rails API and React shell.
- PostgreSQL schema and migrations.
- Authentication/authorization and organization scoping.
- Employee, department, and organization domain.
- Seed script for 10,000 employees.
- Test factories and CI pipeline.

**Exit criteria:** secure shell and deterministic seed at target scale.

## 7.3 Phase 2 — Compensation and salary profiles (2–3 weeks)

- Salary profile CRUD and verification workflow.
- Effective-dated salary structures and components.
- Appraisal timeline and pending/awaiting/suspended dashboards.
- Admin/HR React screens.
- Salary import preview and reconciliation.

**Exit criteria:** compensation can be created, approved, and selected correctly by effective date.

## 7.4 Phase 3 — Payroll calculation engine (3–4 weeks)

- Money and rounding primitives.
- Calendar/payable-day resolver.
- Leave/attendance snapshot integration or import.
- Legacy baseline PF/ESIC/PT/TDS policy engine.
- Gross/deduction/net calculation and component lines.
- Draft payroll run, recalculation, exception states, and audit.

**Exit criteria:** calculations reconcile with documented test vectors and source snapshots.

## 7.5 Phase 4 — Approval and disbursement (2–3 weeks)

- Payroll submission and approval states.
- Separation/final settlement workflow.
- Locked run and immutable item snapshots.
- Payment batch, status, and retry model.
- Bank/payment file exports.
- Payslip PDF and employee self-service download.

**Exit criteria:** complete controlled workflow has no silent mutation after lock.

## 7.6 Phase 5 — Reporting, scale, and deployment (2–3 weeks)

- Payroll, statutory, deduction, and exception reports.
- High-volume index/query tuning.
- Worker throughput and restart testing.
- PDF/export scale tests.
- Deployment, monitoring, backup, and restore validation.
- Migration rehearsal and reconciliation.

**Exit criteria:** MVP acceptance criteria pass in a deployed staging environment.

## 7.7 Phase 6 — Production pilot and cutover (2–4 weeks)

- Restricted pilot organizations/employee population.
- Parallel payroll run against the legacy process or spreadsheet.
- Variance sign-off.
- Employee communication and support process.
- Controlled production cutover and rollback drill.

**Exit criteria:** approved reconciliation and operational readiness.

## 7.8 Dependencies

- HR/Finance owners for requirements and policy approval.
- Legal/statutory policy experts for rate and threshold validation.
- Clean employee/organization/office master data.
- Attendance and leave source data/export contract.
- Bank account and payment file format requirements.
- Email/provider and document storage configuration.
- PostgreSQL/Redis/object-storage/deployment environment.

## 7.9 Risk and mitigation

| Risk | Impact | Mitigation |
|---|---|---|
| Statutory rules become incorrect or outdated | high | effective-dated policy versions, legal sign-off, test vectors |
| Floating-point money calculations | high | integer minor units/decimal arithmetic and invariant tests |
| 10,000 employee batch misses or duplicates records | high | unique constraints, idempotency, resumable batches |
| Approved/paid payroll is mutated | high | immutable run snapshots and adjustment runs |
| Sensitive bank/statutory data exposure | high | field masking, encryption, MFA, audit, export approval |
| Legacy data quality differs | medium/high | import preview, reconciliation, migration test and cutover |
| Long-running PDF exports block API | medium | Sidekiq jobs and signed object URLs |
| Tax rules differ across countries | high | separate policy engine and jurisdiction configuration |
| Manual corrections bypass approval | medium | state guards and separation of duties |

## 7.10 Future enhancements

- Direct bank and payment-provider integrations.
- Automated statutory filings and e-challans.
- Multi-country tax engines and local payroll compliance.
- Compensation and benefits planning.
- Variable pay, bonus, and equity plans.
- Expense reimbursement and travel advances.
- Payslip email/SMS notification preferences.
- Employee tax declaration and proof management.
- General ledger and ERP integration.
- Data warehouse exports and payroll cost analytics.
- Mobile employee and manager experience.
- Configurable workflow designers and digital signatures.
- Real-time attendance integration.
- AI-assisted exception explanation and reconciliation, with mandatory deterministic source-of-truth calculations.

## 7.11 Current repository structure

```text
salary-management-system/
  app/                   # Ruby on Rails API and UI-serving controllers
  config/                # Routes and Rails configuration
  db/                    # Schema, migrations, and seed data
  frontend/              # React + TypeScript application
  public/ui/             # Generated React build served by Rails
  docs/
  .github/               # CI workflows and dependency updates
  package.json           # Project-level development commands
  README.md
```

## 7.12 Future implementation and hardening backlog

The original blueprint predates the current application. Some foundation and payroll workflow items below are already implemented; use the [user and operations guide](./USER-GUIDE.md) as the current feature reference.

1. Rails API project, PostgreSQL, Redis, and React scaffold.
2. Auth, organization scoping, and role/permission framework.
3. Employee and salary-profile domain.
4. Effective-dated salary structures and components.
5. Money and payroll policy primitives.
6. Payroll run/item lineage and state machine.
7. Payroll worker and 10,000 employee seed.
8. Leave/attendance snapshot and exception system.
9. Approval and lock workflows.
10. Payment export and outcome tracking.
11. Payslip generation and employee view.
12. Reporting, reconciliation, audit, deployment, and migration rehearsal.
