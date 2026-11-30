# Salary Management System API

Ruby on Rails JSON API for the payroll application.

## Requirements

- Ruby 3.4.1
- Bundler
- SQLite for development/test
- PostgreSQL for production
- Redis for background jobs

## Setup

```bash
bundle install
bin/rails db:prepare
```

Development and test use SQLite. Production uses PostgreSQL through `DATABASE_URL`.
Development and production run Sidekiq through Active Job; test uses the Rails test queue adapter.

## Seed data

The application provides repeatable seed profiles. Every profile resets the `ACME Global` demo organization and recreates only that organization's demo payroll data before inserting the requested profile.

| Profile | Command | Employees | Profiles and salary structures | Demo users | Statutory policies |
|---|---|---:|---:|---:|---:|
| Small | `bin/rails seed:profile:small` | 1,000 | 1,000 each | 3 | 1 |
| Medium | `bin/rails seed:profile:medium` | 5,000 | 5,000 each | 3 | 1 |
| Large | `bin/rails seed:profile:large` | 10,000 | 10,000 each | 3 | 1 |

The default `bin/rails db:seed` command uses the large profile:

```bash
bin/rails db:seed
```

Or select a profile explicitly:

```bash
bin/rails seed:profile:small
bin/rails seed:profile:medium
bin/rails seed:profile:large
```

The seed implementation is in [db/seed_profiles.rb](db/seed_profiles.rb), with Rails tasks in [lib/tasks/seed_profiles.rake](lib/tasks/seed_profiles.rake). Running a profile repeatedly replaces the previous ACME employee, profile, structure, policy, and demo-user seed records. It does not clear unrelated organizations in the database.

Each employee receives a verified salary profile and active 2024 salary structure. Payroll values vary deterministically from the employee index. The seed creates one active US statutory policy and three demo users:

- `superadmin@example.com` — Super Admin
- `admin@example.com` — Admin
- `hr@example.com` — HR

The password for all three demo users is `Password123!`.

Resetting the complete database is also available:

```bash
bin/rails db:drop db:prepare db:seed
```

## Run

```bash
bin/rails server
```

The API listens on `http://localhost:3000` by default.

Start Redis and a Sidekiq worker in separate terminals for background payroll, payment, and attendance-import work:

```bash
redis-server
REDIS_URL=redis://127.0.0.1:6379/0 bin/jobs
```

Set `REDIS_URL` to the managed/private Redis connection string in production. The deployment config runs `bin/jobs` as a separate worker process. Payroll preparation, recalculation, payroll locking/payslip creation, payment batch creation/settlement, and attendance imports return a queued operation ID; clients can poll `GET /api/v1/background_operations/:id` for queued, running, completed, or failed status.

Development demo accounts use password `Password123!`:

- `superadmin@example.com` — Super Admin
- `admin@example.com` — Admin
- `hr@example.com` — HR

Health checks:

```bash
curl http://localhost:3000/up
curl http://localhost:3000/api/v1/health
```

## Test

```bash
RAILS_ENV=test bin/rails db:schema:load
bundle exec rspec
bin/rails test test/services
```

RSpec model and request specs use FactoryBot for data setup and Shoulda Matchers for common model assertions. They cover login/roles, organization-scoped employee pagination, payroll lifecycle and exception recalculation, attendance imports, statutory policy activation, payslip PDFs, bank export, and payment settlement. Minitest remains in use for service tests.

## Frontend integration

The React UI is built into `public/ui/` and served by Rails at `/`. The API remains available at `/api/v1` on the same origin. For hot reload, Vite runs separately and proxies API requests to Rails:

```bash
npm --prefix frontend ci
npm run web:dev
```

Build the UI for Rails to serve it:

```bash
npm run web:build
bin/rails server
```

Authorization roles and shared role-level permissions are defined in CanCanCan's `Ability` class. Organization-specific record scoping remains enforced by each API query.

Authenticate with:

```bash
curl -X POST http://localhost:3000/api/v1/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"hr@example.com","password":"Password123!"}'
```

Send the returned token as `Authorization: Bearer TOKEN` to protected endpoints. Set `DEVISE_JWT_SECRET_KEY` in production.

## Role-based access

All protected endpoints require a valid Devise JWT bearer token. Authorization and organization scoping are enforced by the Rails API. Super Admin can access any organization; Admin and HR are scoped to their own organization. Employee accounts are linked to one employee profile and are restricted to their own attendance self-service.

| Capability | Super Admin | Admin | HR | Employee |
|---|---|---|---|---|
| Organization list/detail | All organizations | Own organization | Own organization | Own organization context |
| Create/update/archive organizations | Yes | No | No | No |
| View user accounts | All accounts | Own organization accounts | No | No |
| Create/update/deactivate user accounts | All non-Super-Admin accounts | Own HR/Employee accounts | No | No |
| Provision Admin | Yes | No | No | No |
| Provision HR/Employee | Any active organization | Own organization | No | No |
| Employee profile CRUD/separation | All organizations | Own organization | Own organization | No |
| Verify payroll bank profile | Yes | Yes | No | No |
| Salary structure read/create/edit | All organizations | Own organization | Own organization | No |
| Approve salary structures | Yes | Yes | No | No |
| Attendance list/import | All organizations | Own organization | Own organization | Own attendance only |
| Submit attendance | No | No | No | Own linked employee only |
| Approve/reject attendance | Yes | Yes | Yes | No |
| Payroll view/prepare/recalculate/submit | All organizations | Own organization | Own organization | No |
| Approve/lock payroll | Yes | Yes | No | No |
| Payslip read/PDF | All organizations | Own organization | Own organization | No |
| Payment-batch read | All organizations | Own organization | Own organization | No |
| Create/export/mark payment batch paid | Yes | Yes | No | No |
| Statutory policy read | All organizations | Own organization | Own organization | No |
| Create/edit/activate statutory policy | Yes | Yes | No | No |
| Audit event read | All organizations | Own organization | No | No |

Super Admins provision organization Admin, HR, and Employee accounts. Admins can provision HR and Employee accounts only in their organization; an Employee account must reference an active employee in that same organization. Admins can manage HR/Employee users, but not other Admin or Super Admin accounts. HR and Employee roles cannot manage user accounts.

Admins and HR can create, update, and separate employees; only Admin and Super Admin can verify bank profiles. Any change to verified bank details resets the profile to onboarding.

HR, Admin, and Super Admin can prepare/recalculate/submit payroll, import attendance, view payslips, and view payment batches. Only Admin and Super Admin can approve/lock payroll, approve salary structures, configure statutory policies, create/export/mark payment batches paid, and view audit events. HR can review attendance submissions, but cannot approve payroll or bank profiles. A payroll submitter cannot approve the same run.

Employees can read only their own attendance and submit their own monthly attendance. The API ignores caller-supplied employee or organization identifiers and derives both from the authenticated employee account. HR, Admin, or Super Admin approval is required before self-submitted attendance is used in payroll. Rejections require a reason, and rejected records can be corrected and resubmitted. Approved records cannot be edited by employees. Trusted attendance imports are approved at import. Pending/rejected attendance creates a payroll exception until the record is approved or otherwise replaced and payroll is recalculated. Employee submissions for future periods are rejected.

Statutory policies are selected by each employee's payroll country (falling back to the organization country) and run period. Multiple countries may each have active policies for an organization; overlapping effective dates for the same country are rejected. Payroll generates an exception when no active policy applies rather than applying a rate from another country.

Only draft salary structures and statutory policies are editable. A payroll run with exceptions must be recalculated after fixing source data before it can be submitted. Locking a run generates immutable payslip snapshots. One payment batch is allowed per locked run; settlement recording requires at least one payable item and no missing bank details.

The bank export is an NEFT CSV download only. No bank API, payment initiation, or bank settlement callback is integrated; an administrator records the external payment reference after confirming the transfer.

Payslip PDFs are rendered with Prawn and Prawn Table from locked payroll and identity snapshots. They include organization branding (a generated monogram until a logo field is configured), employee and period details, earnings, deductions, employer contributions, net pay, masked bank details, and authorization status. The pay date uses the recorded payment date when the batch is paid; otherwise it is labeled as the scheduled period-end date.

Bank account numbers are stored using Rails Active Record Encryption. Production deployments must configure stable `ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY`, `ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY`, and `ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT` secrets and keep protected backups. Do not rotate or lose them without an encryption-key rotation plan.

## Payroll operation endpoints

```text
POST /api/v1/payroll_runs
POST /api/v1/payroll_runs/:id/recalculate
POST /api/v1/payroll_runs/:id/submit
POST /api/v1/payroll_runs/:id/approve
POST /api/v1/payroll_runs/:id/lock
GET  /api/v1/payroll_runs/:id?page=1&per_page=25
GET  /api/v1/background_operations/:id
POST /api/v1/organizations
POST /api/v1/users
POST /api/v1/employees
GET  /api/v1/employees/:id
POST /api/v1/employees/:id/verify_payroll_profile
POST /api/v1/statutory_policies
GET  /api/v1/payslips/:id

POST /api/v1/salary_structures
PATCH /api/v1/salary_structures/:id
POST /api/v1/salary_structures/:id/approve

POST /api/v1/attendance_imports
GET  /api/v1/attendance_records
POST /api/v1/attendance_records
POST /api/v1/attendance_records/:id/approve
POST /api/v1/attendance_records/:id/reject
GET  /api/v1/audit_events?event_action=payroll_run.locked

POST /api/v1/payment_batches
GET  /api/v1/payment_batches/:id/export
POST /api/v1/payment_batches/:id/pay
```

`POST /api/v1/attendance_records` accepts employee-submitted `period` (`YYYY-MM`), `present_days`, `lop_days`, and optional `compoff_days`. The authenticated Employee account determines the employee and organization. `POST /api/v1/attendance_records/:id/reject` requires a `review_notes` reason.

Payroll preparation/recalculation, payroll locking, attendance imports, payment batch creation, and payment settlement return `202 Accepted` with a background operation ID. Poll the operation endpoint for completion or a user-safe failure message before assuming the work has finished.

## Production

Set:

```text
DATABASE_URL=postgresql://USER:PASSWORD@HOST:5432/DATABASE
RAILS_MASTER_KEY=your-rails-master-key
ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY=deployment-secret
ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY=deployment-secret
ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT=deployment-secret
```

Build the UI, prepare, and run:

```bash
npm run web:build
RAILS_ENV=production bin/rails db:prepare
RAILS_ENV=production bin/rails server
```
