# 6. Security, Operations, and Quality

## 6.1 Roles and permissions

Recommended permissions are additive and organization-scoped.

| Role | Employee profile | Salary structure | Payroll draft | Approval | Disbursement | Audit |
|---|---|---|---|---|---|---|
| HR Operations | create/update own scope | create/update | read | no | no | limited |
| Payroll Administrator | read/mask | read/update | prepare/recalculate | submit | prepare files | limited |
| Payroll Approver | read/mask | read | read/submit | approve/lock | no | read |
| Finance | read/mask | read | read | read | approve payment/reconcile | read |
| Employee | own limited profile | own snapshot | no | no | own payslip | no |
| Auditor | read only | read only | read only | read only | read only | full |
| System Administrator | organization setup | policy setup | system operations | no salary override | integration setup | full |

## 6.2 Separation of duties

- The user who prepares a payroll run should not be the only required approver for its approval/lock.
- A salary structure creator can submit but cannot approve their own high-impact change unless policy explicitly allows lower-risk changes.
- Payment file generation and reconciliation require separate finance/system permissions.
- Sensitive field export must require a higher privilege and reason code.

## 6.3 Data protection

- Encrypt sensitive data at rest using application or database encryption.
- Mask account numbers and statutory IDs in list/detail APIs unless explicit permission exists.
- Store unmasked bank data only in encrypted columns or secrets; payment export receives a tightly scoped server transformation.
- Avoid logging account numbers, IDs, or complete payment payloads.
- Purge or de-identify source payloads according to retention policy.
- Restrict production database access to break-glass service identities.

## 6.4 Security controls

- Strong authentication and MFA for HR, approver, finance, and admin roles.
- Session rotation and short access-token lifetimes.
- CSRF and CORS protection.
- RBAC/Pundit policy checks on every mutation and sensitive read.
- Parameter allowlists and file validation.
- Background-job argument validation and reauthorization of organization scope.
- Signed downloadable URLs and immutable object storage policies.
- Security dependency scanning and secret scanning.
- Dependency pinning and repeatable builds.

## 6.5 Testing strategy

### Unit tests

- Salary structure effective-date selection.
- Basic/HRA calculation and rounding.
- LOP/com-off/day-count calculations.
- Gross/employee deduction/net/employer cost invariants.
- PF/ESIC/PT/TDS policy engines.
- State-transition guards and rerun/correction behavior.
- Money calculation properties and overflow protection.

### Integration tests

- Organization-scoped employee and payroll APIs.
- Payroll run creation and worker retries.
- Approved leave/attendance snapshot resolution.
- Audit and approval transitions.
- Payslip generation and payment-file generation.
- Import preview and commit behavior.

### End-to-end tests

- HR profile onboarding and verification.
- Appraisal creation and effective activation.
- Draft payroll → submission → approval → lock.
- Employee payslip access.
- Separation/final settlement.
- Exception correction and rerun.

### Scale tests

- 10,000 employee seed/import.
- Payroll batch preparation with 1,000/10,000 employee fixtures.
- Employee and run detail list pagination.
- Recalculation concurrency and idempotency.
- Database query plans for high-frequency indexes.

## 6.6 Deployment

- Separate frontend static bundle and Rails API deployment.
- Dockerized Rails API and React build.
- PostgreSQL managed service with point-in-time restore.
- Redis/Sidekiq managed or dedicated service.
- Object storage for artifacts with private buckets.
- Environment-specific secret stores and non-production data scrubbing.
- Blue/green or rolling Rails deployment.
- CDN for frontend static assets.
- Health/readiness/liveness endpoints for API and worker processes.

## 6.7 Observability

- Structured JSON application logs without sensitive fields.
- Correlation/request IDs across API, jobs, and artifact generation.
- Metrics for run duration, item throughput, error count, job retries, payment failures, and query latency.
- Traces for payroll API and job workflows.
- Alerts for stuck payroll jobs, reconciliation mismatches, failed exports, and database saturation.
- Audit export dashboard for salary/payroll changes.

## 6.8 Data and operational resilience

- Backups, PITR, restore testing, and encrypted snapshots.
- Idempotent job retry keys.
- Staged background processing with resumable batches.
- Run-level and item-level error capture.
- Circuit breakers around external integrations.
- Manual reconciliation tools for failed bank outputs.
- Disaster recovery documented with RPO/RTO targets.

## 6.9 Quality gates

- No merge without focused unit/integration tests.
- No schema migration without rollback and sample-data plan.
- No payroll code merge without model/property tests for gross and net invariants.
- No approval/payment endpoint merge without authorization and audit tests.
- Seed script must complete and run against a clean database.
- Production release requires reconciliation and security sign-off.
