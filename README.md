# Salary Management System

A Ruby on Rails payroll application that serves a React + TypeScript UI and JSON API for managing employee compensation and monthly payroll runs.

## Repository structure

```text
salary-management-system/
├── app/       # Rails API and UI-serving controllers
├── config/    # Rails configuration and routes
├── db/        # Schema, migrations, and seed data
├── frontend/  # React + TypeScript source and Vite config
├── docs/      # User, architecture, and operations documentation
└── public/ui/ # Generated UI assets served by Rails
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
bundle install
bin/rails db:prepare
npm --prefix frontend ci
```

The development database is initialized with SQLite in `db/development.sqlite3`.

## Load seed data

The API provides repeatable seed profiles for UI, API, pagination, and payroll-load testing:

| Profile | Command | Employees |
|---|---|---:|
| Small | `bin/rails seed:profile:small` | 1,000 |
| Medium | `bin/rails seed:profile:medium` | 5,000 |
| Large | `bin/rails seed:profile:large` | 10,000 |

The default `db:seed` command loads the large profile:

```bash
bin/rails db:seed
```

Each profile replaces only the existing `ACME Global` demo organization and recreates:

- one active organization;
- the selected employee count;
- one verified, active salary profile per employee;
- one active salary structure per employee;
- one active US statutory policy;
- Super Admin, Admin, and HR demo users.

Running profiles repeatedly is safe. It does not delete unrelated organizations or their data.

Development demo credentials, password `Password123!`:

- `superadmin@example.com`
- `admin@example.com`
- `hr@example.com`

To reset the entire local database and load the large profile:

```bash
bin/rails db:drop db:prepare db:seed
```

## Run the application

Open two terminals.

### Terminal 1: Rails

```bash
bin/rails server
```

Rails serves the application at `http://localhost:3000`.

### Terminal 2: Vite development server

```bash
npm run web:dev
```

Vite provides hot reload at `http://localhost:5173` and proxies `/api` requests to Rails. To serve the built UI from Rails instead, run `npm run web:build` before starting Rails. The UI is then available from the Rails root URL.

For a separate API origin during development, set:

```bash
VITE_API_URL=https://your-api.example/api/v1 npm run web:dev
```

Cross-origin access is only needed when the UI and API are deployed on different origins. Configure the allowed development origin with:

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

Every protected API request requires a valid Devise JWT bearer token. Access is enforced by the Rails API, not just by hiding frontend navigation. Non-Super-Admin accounts are scoped to their assigned organization; an Employee account is additionally linked to exactly one employee profile.

| Capability | Super Admin | Admin | HR | Employee |
|---|---:|---:|---:|---:|
| View organizations | All organizations | Own organization | Own organization | Own organization context |
| Create, edit, or archive organizations | Yes | No | No | No |
| View user accounts | All accounts | Own organization accounts | No | No |
| Create/update/deactivate user accounts | All non-Super-Admin accounts | Own organization HR/Employee accounts | No | No |
| Provision an organization Admin | Yes | No | No | No |
| Provision HR or Employee accounts | Any active organization | Own organization | No | No |
| Create, view, edit, and separate employee profiles | All organizations | Own organization | Own organization | No |
| Verify employee bank/payroll profiles | Yes | Yes | No | No |
| View, create, and edit salary structures | All organizations | Own organization | Own organization | No |
| Approve salary structures | Yes | Yes | No | No |
| View and import attendance | All organizations | Own organization | Own organization | Own submissions only |
| Submit monthly attendance | No | No | No | Own linked employee only |
| Approve or reject attendance submissions | Yes | Yes | Yes | No |
| View and prepare/recalculate/submit payroll runs | All organizations | Own organization | Own organization | No |
| Approve and lock payroll runs | Yes | Yes | No | No |
| View payslips | All organizations | Own organization | Own organization | No |
| View payment batches | All organizations | Own organization | Own organization | No |
| Create payment batches, export bank files, mark paid | Yes | Yes | No | No |
| View statutory policies | All organizations | Own organization | Own organization | No |
| Create, edit, or activate statutory policies | Yes | Yes | No | No |
| View audit events | All organizations | Own organization | No | No |

#### Role details

- **Super Admin:** platform-level access. Creates, edits, and archives organizations; views data across organizations; provisions Admin, HR, and Employee accounts; and can perform organization-level HR/Admin workflows, review audit events, configure country policies, and operate payroll and payment batches. Super Admin accounts are not provisioned through the user-management screen.
- **Admin:** manages payroll for their own organization. Can create/update/separate employees, verify payroll bank profiles, approve salary structures, create and activate statutory policies, review attendance submissions, approve and lock payroll, create/export/settle payment batches, view audit events, and manage HR/Employee accounts for their organization. Cannot create an organization or provision another Admin.
- **HR:** runs day-to-day payroll preparation for their own organization. Can view and manage employee profiles, view/create/edit pending salary structures, view and import attendance, approve/reject employee-submitted attendance, view statutory policies, prepare/recalculate/submit payroll, and view payslips and payment-batch details. Cannot manage accounts, verify bank profiles, approve salary structures or payroll, change statutory policies, create/export/settle payment batches, or view audit events.
- **Employee:** has self-service access only. Can view their own attendance submissions and submit monthly present, loss-of-pay, and comp-off day totals for their linked employee profile. Cannot choose an employee or organization in the submission; organization, employee, and country are taken from the authenticated account and employee profile. Cannot view employee directories, salary structures, payroll runs, payslips, payment information, statutory policies, imports, or audit events.

**Employee account setup:** An Admin or Super Admin creates an Employee account from **User access**, selects an active employee in the same organization, and sets the initial password. The account email can be set to match the employee's work email. No Employee demo account is seeded by default. Employee accounts can be managed/deactivated by an Admin within that organization or by a Super Admin. HR cannot create or manage user accounts.

**Attendance approval and payroll:** Employee attendance submissions are pending until an HR, Admin, or Super Admin approves them. Rejections require a reason; the employee can correct and resubmit rejected attendance. Approved records cannot be changed by the employee. HRIS/imported attendance is recorded as approved. Pending or rejected attendance causes a payroll exception for that employee; resolve or approve the attendance and recalculate payroll before submitting the run. The payroll calculation matches the employee's country to an effective policy configured for that organization and period; it does not borrow another country's rates.

Organizations are archived rather than deleted, user accounts are deactivated rather than removed, and employees are separated rather than physically deleted. These actions preserve payroll and audit history. Deactivated users and users assigned to inactive organizations cannot authenticate or continue using an old token. Employee attendance submission also requires that the linked employee remains active.

Set `DEVISE_JWT_SECRET_KEY` in production to a strong secret that is separate from the Rails secret key.
Bank account numbers are encrypted with Rails Active Record Encryption. Configure stable production-only values for `ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY`, `ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY`, and `ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT` in the deployment secret manager. Back them up securely and do not rotate them without an encryption-key rotation plan; loss of these keys makes encrypted bank data unreadable.

## Payroll workflows

1. A Super Admin creates an organization with its legal name, country, currency, and optional address/contact details, then provisions its Admin and HR accounts. An Admin can provision HR and employee accounts within their own organization, linking each employee login to one active employee profile.
2. HR creates an employee profile with the payroll country, employment information, tax eligibility, and bank information. Bank details stay unverified until an Admin verifies them. Updating verified bank details returns the profile to onboarding.
3. HR creates an effective-dated salary structure. It stays pending until an administrator approves it; approved structures replace overlapping active structures without editing locked payroll snapshots.
4. An administrator creates and activates effective-dated statutory policies per country. The same organization can have active policies for multiple countries; only overlapping effective dates for the same country are blocked. Payroll uses the employee's payroll country, falling back to the organization's country. If no active policy applies for that country and month, the employee's payroll item is held as an exception rather than silently using another country's rate.
5. Employees can submit their monthly present, loss-of-pay, and comp-off day totals from their self-service attendance page. HR, Admin, or Super Admin must approve submissions before they affect payroll; rejections require a reason and can be resubmitted. HR, Admin, and Super Admin can also import attendance/leave records from a trusted source, which are treated as approved facts. Employee submissions are scoped to the logged-in employee and cannot be made for another employee.
6. HR prepares a regular, correction, or final-settlement run. Pending or rejected attendance creates a payroll exception until reviewed; once approved, salary components are prorated in integer minor currency units and country-specific statutory policies are matched using the employee's country within the selected organization.
7. HR resolves missing-data exceptions (for example, by creating and getting a salary structure approved, configuring a country policy, or correcting attendance), then recalculates the exception run and submits a clean draft.
8. An administrator approves and locks the submitted run. Locking freezes payroll calculations, employee/company identity details, and generates downloadable detailed payslip PDFs. Employee, salary structure, payroll run, and payslip detail pages expose the connected records and history.
9. An administrator creates one payment batch per locked payroll run, reviews payable/missing-bank rows, exports the supported NEFT CSV, and records the settlement reference after confirming the payment externally.

The application does **not** connect to a bank or transmit money. CSV generation and manual settlement recording must not be treated as confirmation from a bank. Only the NEFT CSV format is implemented. Statutory rates are configurable, but the application does not guarantee legal compliance or calculate progressive TDS slabs.

Money entered in salary and statutory forms uses the organization's selected currency. Salary CTC, basic, and HRA are currently monthly amounts; the payroll calculation currently pays basic plus HRA, prorated by payable days. Monetary API fields use integer minor units (for example, cents/paise).

## API endpoints

- `GET /up` — Rails health check
- `GET /api/v1/health` — application health check
- `GET /api/v1/organizations`
- `GET /api/v1/organizations/:id`
- `POST /api/v1/organizations`, `PATCH/DELETE /api/v1/organizations/:id` — Super Admin create/update/archive
- `GET/POST /api/v1/users`, `PATCH/DELETE /api/v1/users/:id` — organization-scoped account management
- `GET /api/v1/employees?organization_id=:id`
- `GET /api/v1/employees/:id`
- `POST /api/v1/employees`, `PATCH/DELETE /api/v1/employees/:id` — create/update/separate employee
- `POST /api/v1/employees/:id/verify_payroll_profile` — Admin bank-profile verification
- `GET/POST /api/v1/attendance_records` — HR attendance list / linked employee monthly self-submission
- `POST /api/v1/attendance_records/:id/approve` — HR/Admin attendance approval
- `POST /api/v1/attendance_records/:id/reject` — HR/Admin rejection (requires `review_notes`)
- `GET /api/v1/payroll_runs?organization_id=:id`
- `POST /api/v1/payroll_runs`
- `GET /api/v1/payroll_runs/:id?page=:page&per_page=:size`
- `POST /api/v1/payroll_runs/:id/recalculate` — recompute a run with unresolved exceptions
- `POST /api/v1/payroll_runs/:id/submit`
- `POST /api/v1/payroll_runs/:id/approve`
- `POST /api/v1/payroll_runs/:id/lock`
- `GET/POST /api/v1/salary_structures`, `PATCH /api/v1/salary_structures/:id`, `POST /api/v1/salary_structures/:id/approve`
- `GET /api/v1/payslips`, `GET /api/v1/payslips/:id`, and `GET /api/v1/payslips/:id/pdf`
- `GET/POST /api/v1/payment_batches`, `GET /api/v1/payment_batches/:id/export`, `POST /api/v1/payment_batches/:id/pay`
- `GET/POST /api/v1/statutory_policies?country_code=XX`, `PATCH /api/v1/statutory_policies/:id`, and `POST /api/v1/statutory_policies/:id/activate`
- `GET /api/v1/audit_events`
- `GET /api/v1/attendance_imports`, `GET /api/v1/attendance_records`, and `POST /api/v1/attendance_imports`
- `POST /api/v1/integrations/attendance`

Collection endpoints support `page` and `per_page` query parameters (default 25, maximum 100) and return `{ "data": [...], "meta": { "page", "per_page", "total", "total_pages" } }`. Detail endpoints with large child collections, including payroll-run items, payment-batch items, and attendance-import records, accept the same parameters and return pagination metadata.

Example payroll preparation request:

```bash
curl -X POST http://localhost:3000/api/v1/payroll_runs \
  -H 'Content-Type: application/json' \
  -d '{"organization_id":1,"period":"2026-11","run_type":"regular"}'
```

## Run tests and builds

### Rails tests

```bash
RAILS_ENV=test bin/rails db:schema:load
bundle exec rspec
bin/rails test test/services
```

### React checks

```bash
npm run web:lint
npm run web:build
```

## Production configuration

Production uses PostgreSQL through `DATABASE_URL`:

```text
DATABASE_URL=postgresql://USER:PASSWORD@HOST:5432/DATABASE
RAILS_MASTER_KEY=your-rails-master-key
ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY=deployment-secret
ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY=deployment-secret
ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT=deployment-secret
```

Build the React UI, then prepare the production database and start Rails:

```bash
npm run web:build
RAILS_ENV=production bin/rails db:prepare
RAILS_ENV=production bin/rails server
```

## Current implementation status

Implemented and testable:

- Devise JWT login/logout and role-based access
- Super Admin, Admin, HR, and employee roles
- Super Admin organization setup and user provisioning, with organization-scoped Admin/HR accounts and employee-linked self-service accounts
- Organization-scoped employee CRUD, payroll profile verification, employee detail history, and non-destructive separation
- 10,000-employee seeding
- Effective-dated salary structures with pending/approve workflow
- Payroll run creation, exception recalculation, submit, approve, and lock controls with paginated item details
- Detailed payslip show pages and PDF generation from locked employee, organization, and payroll snapshots
- Single-batch-per-run disbursement tracking with masked bank details, NEFT CSV export, and manual settlement references
- Effective-dated, country-specific statutory policy configuration (PF/ESIC/PT/TDS), automatically selected by employee payroll country; missing policies create payroll exceptions
- Searchable employee salary management with pending structure edits and administrative approval
- Auditable payroll, salary, statutory, attendance, payslip download, export, and payment actions
- Validated attendance imports and employee-submitted, HR-approved monthly attendance used in country-specific payroll calculations
- React workspace for HR, payroll, payments, statutory policy, attendance, and audit

The production React UI and API are served from the same Rails origin. Use Vite at `http://localhost:5173` only when developing with hot reload.

## Troubleshooting

- If the frontend cannot call the API in development, confirm Rails is running on port 3000 and use `npm run web:dev` so Vite proxies `/api` requests.
- If Rails reports a missing database file or schema, run `bin/rails db:prepare` from the project root.
- After pulling or changing migrations, run `bin/rails db:prepare` from the project root, then restart the Rails server.
- If seed data has duplicate names or employees, reset development data with `bin/rails db:drop db:prepare` before reseeding.
- The development/demo seeds include predictable test bank details and weak demo credentials. Never use them in a live environment.
- This local setup uses SQLite. Run the full migration and test suite against PostgreSQL and complete a security/compliance review before production deployment.

## Documentation index

- [Requirements](docs/01-requirements.md) — functional and non-functional requirements
- [Functional blueprint](docs/02-functional-blueprint.md) — domain workflows and feature scope
- [Salary disbursement rules](docs/03-salary-disbursement-rules.md) — payroll and payout rules
- [Database architecture](docs/04-database-architecture.md) — models, relationships, and persistence design
- [API and frontend architecture](docs/05-api-and-frontend-architecture.md) — Rails API and React integration
- [Security, operations, and quality](docs/06-security-operations-and-quality.md) — security, deployment, and testing guidance
- [Roadmap](docs/07-roadmap-and-future-enhancements.md) — planned enhancements and known expansion areas
- [Architecture overview](docs/ARCHITECTURE-OVERVIEW.md) — system-level technical summary
- [Rails API reference](docs/RAILS-API.md) — endpoint-oriented API documentation
- [Project plan](docs/PROJECT-PLAN.md) — implementation planning and delivery context
- [Payroll state diagram](docs/diagrams/payroll-state.mmd) — payroll lifecycle state machine
- [System context diagram](docs/diagrams/system-context.mmd) — application and integration boundaries
