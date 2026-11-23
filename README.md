# Payroll Platform

A separate React.js and Ruby on Rails payroll application for managing employee compensation and monthly payroll runs.

## Repository structure

```text
payroll-platform/
├── apps/
│   ├── api/   # Ruby on Rails JSON API
│   └── web/   # React + TypeScript frontend
├── package.json
└── README.md
```

## Prerequisites

- Ruby 3.4.1
- Bundler
- Node.js 22 or later
- npm
- PostgreSQL 12 or later for production
- SQLite is used for local development and test databases

No PostgreSQL setup is required for local development because SQLite is configured automatically.

## First-time setup

From the repository root:

```bash
cd apps/api
bundle install
bin/rails db:prepare

cd ../web
npm install
```

The API database is initialized with SQLite in `apps/api/db/development.sqlite3`.

## Load seed data

### Small development dataset

A 100-employee dataset is available for local UI and API development:

```bash
cd apps/api
bin/rails runner 'load Rails.root.join("db/seed_small.rb")'
```

### 10,000-employee dataset

To load the assessment-scale employee dataset:

```bash
cd apps/api
bin/rails db:seed
```

This creates 10,000 employees, salary profiles, and active salary structures. Reseeding does not clear existing employee data; use a clean database before a full seed if needed:

```bash
bin/rails db:drop db:prepare db:seed
```

## Run the application

Open two terminals.

### Terminal 1: Rails API

```bash
cd apps/api
bin/rails server
```

The API runs at `http://localhost:3000`.

### Terminal 2: React frontend

```bash
cd apps/web
npm run dev
```

The frontend runs at `http://localhost:5173`.

The frontend communicates with the API through `http://localhost:3000/api/v1` by default. To use another API origin:

```bash
cd apps/web
VITE_API_URL=http://localhost:3000/api/v1 npm run dev
```

For a Rails API origin other than `http://localhost:5173`, set:

```bash
FRONTEND_ORIGIN=https://your-frontend.example
```

## Authentication

The API uses Devise with JWT bearer tokens.

Development demo accounts, using password `Password123!`:

- `superadmin@example.com` — Super Admin
- `admin@example.com` — Admin
- `hr@example.com` — HR

Log in:

```bash
curl -X POST http://localhost:3000/api/v1/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"hr@example.com","password":"Password123!"}'
```

Use the returned `token` with protected requests:

```bash
curl http://localhost:3000/api/v1/me \
  -H 'Authorization: Bearer YOUR_TOKEN'
```

Log out:

```bash
curl -X DELETE http://localhost:3000/api/v1/logout \
  -H 'Authorization: Bearer YOUR_TOKEN'
```

### Role permissions

- **Super Admin:** access all organizations and perform all operations, including viewing the audit trail.
- **Admin:** configure salary/statutory records, approve and lock payroll, generate bank files, record payment settlement, and view the audit trail within their organization.
- **HR:** import attendance, prepare/recalculate payroll, create/edit pending salary structures, and submit payroll for approval within their organization. HR cannot view the audit trail or perform administrator-only actions.

Set `DEVISE_JWT_SECRET_KEY` in production to a strong secret that is separate from the Rails secret key.
Bank account numbers are encrypted with Rails Active Record Encryption. Configure stable production-only values for `ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY`, `ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY`, and `ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT` in the deployment secret manager. Back them up securely and do not rotate them without an encryption-key rotation plan; loss of these keys makes encrypted bank data unreadable.

## Payroll workflows

1. HR creates an effective-dated salary structure. It stays pending until an administrator approves it; approved structures replace overlapping active structures without editing locked payroll snapshots.
2. An administrator configures and activates a draft statutory policy for the organization's effective period. Validate country-specific rates and thresholds with qualified payroll/legal advisors before use.
3. HR imports attendance/leave records for a month. Invalid or cross-organization employee rows are rejected and summarized in the import history.
4. HR prepares a regular, correction, or final-settlement run. Salary components are prorated in integer minor currency units, and the run captures attendance and statutory calculation details.
5. HR resolves missing-data exceptions (for example, by creating and getting a salary structure approved or correcting attendance), then recalculates the exception run and submits a clean draft.
6. An administrator approves and locks the submitted run. Locking freezes the payroll item snapshot and generates downloadable payslip PDFs.
7. An administrator creates one payment batch per locked payroll run, reviews payable/missing-bank rows, exports the supported NEFT CSV, and records the settlement reference after confirming payment externally.

The application does **not** connect to a bank or transmit money. CSV generation and manual settlement recording must not be treated as confirmation from a bank. Only the NEFT CSV format is implemented. Statutory rates are configurable, but the application does not guarantee legal compliance or calculate progressive TDS slabs.

Money entered in salary and statutory forms uses the organization's selected currency. Salary CTC, basic, and HRA are currently monthly amounts; the payroll calculation currently pays basic plus HRA, prorated by payable days. Monetary API fields use integer minor units (for example, cents/paise).

## API endpoints

- `GET /up` — Rails health check
- `GET /api/v1/health` — application health check
- `GET /api/v1/organizations`
- `GET /api/v1/organizations/:id`
- `GET /api/v1/employees?organization_id=:id`
- `GET /api/v1/employees/:id`
- `GET /api/v1/payroll_runs?organization_id=:id`
- `POST /api/v1/payroll_runs`
- `GET /api/v1/payroll_runs/:id?page=:page&per_page=:size`
- `POST /api/v1/payroll_runs/:id/recalculate` — recompute a run with unresolved exceptions
- `POST /api/v1/payroll_runs/:id/submit`
- `POST /api/v1/payroll_runs/:id/approve`
- `POST /api/v1/payroll_runs/:id/lock`
- `GET/POST /api/v1/salary_structures`, `PATCH /api/v1/salary_structures/:id`, `POST /api/v1/salary_structures/:id/approve`
- `GET /api/v1/payslips` and `GET /api/v1/payslips/:id/pdf`
- `GET/POST /api/v1/payment_batches`, `GET /api/v1/payment_batches/:id/export`, `POST /api/v1/payment_batches/:id/pay`
- `GET/POST /api/v1/statutory_policies`, `PATCH /api/v1/statutory_policies/:id`, and `POST /api/v1/statutory_policies/:id/activate`
- `GET /api/v1/audit_events`
- `GET /api/v1/attendance_imports`, `GET /api/v1/attendance_records`, and `POST /api/v1/attendance_imports`
- `POST /api/v1/integrations/attendance`

Example payroll preparation request:

```bash
curl -X POST http://localhost:3000/api/v1/payroll_runs \
  -H 'Content-Type: application/json' \
  -d '{"organization_id":1,"period":"2026-11","run_type":"regular"}'
```

## Run tests and builds

### Rails tests

```bash
cd apps/api
RAILS_ENV=test bin/rails db:schema:load
bin/rails test
```

### React checks

```bash
cd apps/web
npm run lint
npm run build
```

## Production configuration

Production uses PostgreSQL through `DATABASE_URL`:

```text
DATABASE_URL=postgresql://USER:PASSWORD@HOST:5432/DATABASE
FRONTEND_ORIGIN=https://your-frontend.example
RAILS_MASTER_KEY=your-rails-master-key
ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY=deployment-secret
ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY=deployment-secret
ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT=deployment-secret
```

Then prepare the production database and start the API:

```bash
cd apps/api
RAILS_ENV=production bin/rails db:prepare
RAILS_ENV=production bin/rails server
```

Build the React frontend:

```bash
cd apps/web
npm run build
```

## Current implementation status

Implemented and testable:

- Devise JWT login/logout and role-based access
- Super Admin, Admin, and HR roles
- Organization-scoped employee directory
- 10,000-employee seeding
- Effective-dated salary structures with pending/approve workflow
- Payroll run creation, exception recalculation, submit, approve, and lock controls with paginated item details
- Payslip PDF generation from locked payroll snapshots
- Single-batch-per-run disbursement tracking with masked bank details, NEFT CSV export, and manual settlement references
- Effective-dated statutory policy configuration (PF/ESIC/PT/TDS)
- Searchable employee salary management with pending structure edits and administrative approval
- Auditable payroll, salary, statutory, attendance, payslip download, export, and payment actions
- Validated attendance/leave imports used in monthly payroll calculations
- React workspace for HR, payroll, payments, statutory policy, attendance, and audit

Use `http://localhost:5173` or `http://127.0.0.1:5173` for local frontend testing.

## Troubleshooting

- If the frontend cannot call the API, confirm Rails is running on port 3000. Local CORS allows both `http://localhost:5173` and `http://127.0.0.1:5173`.
- If Rails reports a missing database file or schema, run `bin/rails db:prepare` from `apps/api`.
- After pulling or changing migrations, run `bin/rails db:prepare` from `apps/api`, then restart the Rails server.
- If seed data has duplicate names or employees, reset development data with `bin/rails db:drop db:prepare` before reseeding.
- The development/demo seeds include predictable test bank details and weak demo credentials. Never use them in a live environment.
- This local setup uses SQLite. Run the full migration and test suite against PostgreSQL and complete a security/compliance review before production deployment.
