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

- **Super Admin:** access all organizations and all payroll operations.
- **Admin:** manage and approve payroll within their organization.
- **HR:** prepare and submit payroll and maintain HR records within their organization.

Set `DEVISE_JWT_SECRET_KEY` in production to a strong secret that is separate from the Rails secret key.

## API endpoints

- `GET /up` — Rails health check
- `GET /api/v1/health` — application health check
- `GET /api/v1/organizations`
- `GET /api/v1/organizations/:id`
- `GET /api/v1/employees?organization_id=:id`
- `GET /api/v1/employees/:id`
- `GET /api/v1/payroll_runs?organization_id=:id`
- `POST /api/v1/payroll_runs`
- `GET /api/v1/payroll_runs/:id`
- `POST /api/v1/payroll_runs/:id/submit`
- `POST /api/v1/payroll_runs/:id/approve`
- `POST /api/v1/payroll_runs/:id/lock`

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
- Effective-dated salary structures
- Payroll run creation and exact-minor-unit totals
- Basic React login and payroll overview

Planned but not yet complete:

- Payroll submit/approve/lock UI controls
- Salary structure management UI
- Payslip PDF generation
- Payment batches and bank export
- Statutory policy configuration UI
- Audit event UI
- External attendance/leave integration

Use `http://localhost:5173` or `http://127.0.0.1:5173` for local frontend testing.

## Troubleshooting

- If the frontend cannot call the API, confirm Rails is running on port 3000. Local CORS allows both `http://localhost:5173` and `http://127.0.0.1:5173`.
- If Rails reports a missing database file or schema, run `bin/rails db:prepare` from `apps/api`.
- If seed data has duplicate names or employees, reset development data with `bin/rails db:drop db:prepare` before reseeding.
- This local setup uses SQLite; PostgreSQL-specific features should be tested before production deployment.
