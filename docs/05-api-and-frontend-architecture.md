# 5. Rails API and React Frontend Architecture

## 5.1 Rails application

- Ruby 3.4.1 and Rails 8.1 API application.
- Rails serves the compiled React SPA and JSON API from one origin.
- Vite builds the React app into `public/ui`; Rails serves it at `/` with SPA route fallback.
- In development, Vite provides hot reload and proxies `/api` requests to Rails.
- PostgreSQL primary data store.
- Redis for caching, idempotency locks, and Sidekiq jobs.
- Sidekiq for payroll batches, payslip generation, imports, exports, and notifications.
- ActiveStorage/S3-compatible object storage for payslip/payment artifacts.
- Prawn or an HTML-to-PDF service for payslip PDF generation.
- RSpec, FactoryBot, and Minitest for tests.

## 5.2 React frontend

- React with TypeScript and Vite, built and deployed with the Rails app.
- React Router for application routing.
- React Query/TanStack Query for server-state cache, retries, pagination, and invalidation.
- Zod for form and response validation.

## 5.3 System topology

```text
Browser
   | same-origin HTTPS
   v
Rails application
  - serves compiled React SPA at /
  - serves JSON API at /api/v1
  - authentication/authorization
  - organization scoping
  - services/policy engines
  - JSON serializers
  - audit and state transitions
      |                 |
      v                 v
  PostgreSQL        Redis / Sidekiq
      |
      v
Object storage (payslips, imports, exports)

External attendance/leave and bank systems use controlled integrations,
webhooks/jobs, or manually uploaded approved summaries.
```

## 5.4 Authentication and sessions

- OAuth/OIDC or secure Rails session with CSRF protection.
- JWT only for explicitly designed API clients; access/refresh token lifetime must be short and revocable.
- Organization and role claims must be verified against backend data, not trusted from client input.
- Employee self-service is a limited role that can only access own payslips/profile.

## 5.5 API conventions

- Version under `/api/v1`.
- JSON:API or consistent custom JSON with explicit metadata.
- Cursor or keyset pagination for large result sets; offset pagination only for small report datasets.
- `GET` list/detail, `POST` create/actions, `PATCH` versioned updates.
- Idempotency key header for create-run and payment/payment-file operations.
- RFC 3339 timestamps and ISO country/currency codes.
- API errors use stable codes, HTTP status, user-safe message, and request ID.
- Money fields use integer minor units plus currency or decimal strings. Never send unstructured floats.

## 5.6 Representative endpoints

```text
GET    /api/v1/me
GET    /api/v1/organizations/:id/dashboard

GET    /api/v1/employees
GET    /api/v1/employees/:id
PATCH  /api/v1/employees/:id/salary-profile
PATCH  /api/v1/employees/:id/salary-profile/verification

GET    /api/v1/employees/:id/salary-structures
POST   /api/v1/employees/:id/salary-structures
POST   /api/v1/salary-structures/:id/submit
POST   /api/v1/salary-structures/:id/approve

GET    /api/v1/payroll-runs
POST   /api/v1/payroll-runs
GET    /api/v1/payroll-runs/:id
POST   /api/v1/payroll-runs/:id/recalculate
POST   /api/v1/payroll-runs/:id/submit
POST   /api/v1/payroll-runs/:id/approve
POST   /api/v1/payroll-runs/:id/lock
POST   /api/v1/payroll-runs/:id/payment-file
GET    /api/v1/payroll-runs/:id/items
PATCH  /api/v1/payroll-runs/:run_id/items/:item_id/adjustments

GET    /api/v1/payslips
GET    /api/v1/payslips/:id
GET    /api/v1/payslips/:id/pdf

GET    /api/v1/reports/payroll-summary
GET    /api/v1/reports/statutory
POST   /api/v1/imports/salary-structures
POST   /api/v1/imports/employees
GET    /api/v1/imports/:id

GET    /api/v1/audit-events
```

## 5.7 React feature flow

- Route guards read backend capabilities and organization scope.
- React Query caches employee lists and invalidates on salary mutations.
- Salary structure UI displays an effective timeline and difference preview before submission.
- Payroll preparation displays a job/progress state and refreshes run summary as items complete.
- Payroll item detail includes source snapshots and a component-level calculation trace.
- Exception table supports filters, assignment, and resolution links.
- Approval UI requires confirmation and reason and disables mutation after lock.
- Employee self-service has a simple payslip list/detail route.

## 5.8 Separation of frontend and domain logic

- Frontend validates usability and required fields but is never the source of truth.
- Rails policy/rule engines enforce calculation and authorization rules.
- Frontend receives all effective rates/configuration required for previews where policy permits.
- Frontend previews are estimates; the immutable payroll item is the authoritative result.
- No salary calculation code is duplicated in React except non-authoritative display helpers.

## 5.9 Background jobs

- `PayrollPreparationJob`: creates run items in employee batches.
- `PayrollRecalculationJob`: recalculates draft items or explicit IDs.
- `PayslipGenerationJob`: generates PDFs and stores checksums.
- `PaymentFileGenerationJob`: generates signed, provider-specific export artifacts.
- `SalaryImportJob`: validates/imports and creates preview/results records.
- `ScheduledMonthlyPayrollJob`: organization opt-in run creation on payroll calendar.
- `AuditArchiveJob`: archive export and retention actions.

## 5.10 API security

- Pundit or CanCanCan for domain authorization.
- Explicit organization scoping in every payroll query.
- Field-level masking for bank and statutory fields.
- CSRF protection for cookie-authenticated web sessions.
- CORS allowlist for the React origin.
- Rate limits for login, exports, and sensitive downloads.
- Signed or expiring URLs for files.
- Audit sensitive reads and downloads.

## 5.11 Frontend testing

- Component tests for salary and payroll forms.
- React Query hook tests for loading/empty/error states.
- Route authorization tests.
- Playwright end-to-end flows for HR, approver, and employee personas.
- Accessibility checks and keyboard workflows.
