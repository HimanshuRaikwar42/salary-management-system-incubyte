# Payroll Platform API

Ruby on Rails JSON API for the payroll application.

## Requirements

- Ruby 3.4.1
- Bundler
- SQLite for development/test
- PostgreSQL for production

## Setup

```bash
bundle install
bin/rails db:prepare
```

Development and test use SQLite. Production uses PostgreSQL through `DATABASE_URL`.

## Seed data

Load a small local dataset:

```bash
bin/rails runner 'load Rails.root.join("db/seed_small.rb")'
```

Load the 10,000-employee dataset:

```bash
bin/rails db:seed
```

Reset and reseed development data:

```bash
bin/rails db:drop db:prepare db:seed
```

## Run

```bash
bin/rails server
```

The API listens on `http://localhost:3000` by default.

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
bin/rails test
```

The API tests cover login/roles, organization-scoped employee pagination, payroll lifecycle and exception recalculation, attendance imports, statutory policy activation, payslip PDFs, bank export, and payment settlement.

## Development configuration

The React frontend origin is allowed through CORS:

```bash
FRONTEND_ORIGIN=http://localhost:5173 bin/rails server
```

If `FRONTEND_ORIGIN` is omitted, the API allows `http://localhost:5173` by default.

Authenticate with:

```bash
curl -X POST http://localhost:3000/api/v1/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"hr@example.com","password":"Password123!"}'
```

Send the returned token as `Authorization: Bearer TOKEN` to protected endpoints. Set `DEVISE_JWT_SECRET_KEY` in production.

Super Admins create and archive organizations and provision their Admin, HR, and employee accounts. Organization Admins can provision HR and employee accounts in their own organization. Employee accounts must be linked to one active employee in the same organization. Admins and HR can create, update, and separate employees, but only Admins can verify bank profiles. Any change to verified bank details resets the profile to onboarding.

Payroll preparation and attendance imports are HR-or-higher operations. Employees can submit monthly attendance only for their own linked employee record; HR/Admin approval is required before those facts affect payroll. Rejections require a reason, and employees can correct and resubmit rejected submissions. Pending/rejected submissions create payroll exceptions until resolved. Trusted HRIS attendance imports remain approved facts. Salary structures are created and edited by HR-or-higher but require an administrator to approve. Payroll approval/locking, statutory policy configuration, payment batches, bank export, settlement recording, and audit-event access require an administrator. A payroll submitter cannot approve the same run.

Statutory policies are selected by each employee's payroll country (falling back to the organization country) and run period. Multiple countries may each have active policies for an organization; overlapping effective dates for the same country are rejected. Payroll generates an exception when no active policy applies rather than applying a rate from another country.

Only draft salary structures and statutory policies are editable. A payroll run with exceptions must be recalculated after fixing source data before it can be submitted. Locking a run generates immutable payslip snapshots. One payment batch is allowed per locked run; settlement recording requires at least one payable item and no missing bank details.

The bank export is an NEFT CSV download only. No bank API, payment initiation, or bank settlement callback is integrated; an administrator records the external payment reference after confirming the transfer.

Bank account numbers are stored using Rails Active Record Encryption. Production deployments must configure stable `ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY`, `ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY`, and `ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT` secrets and keep protected backups. Do not rotate or lose them without an encryption-key rotation plan.

## Payroll operation endpoints

```text
POST /api/v1/payroll_runs
POST /api/v1/payroll_runs/:id/recalculate
POST /api/v1/payroll_runs/:id/submit
POST /api/v1/payroll_runs/:id/approve
POST /api/v1/payroll_runs/:id/lock
GET  /api/v1/payroll_runs/:id?page=1&per_page=25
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

## Production

Set:

```text
DATABASE_URL=postgresql://USER:PASSWORD@HOST:5432/DATABASE
FRONTEND_ORIGIN=https://your-frontend.example
RAILS_MASTER_KEY=your-rails-master-key
ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY=deployment-secret
ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY=deployment-secret
ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT=deployment-secret
```

Prepare and run:

```bash
RAILS_ENV=production bin/rails db:prepare
RAILS_ENV=production bin/rails server
```
