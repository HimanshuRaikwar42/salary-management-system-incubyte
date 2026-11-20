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

## Production

Set:

```text
DATABASE_URL=postgresql://USER:PASSWORD@HOST:5432/DATABASE
FRONTEND_ORIGIN=https://your-frontend.example
RAILS_MASTER_KEY=your-rails-master-key
```

Prepare and run:

```bash
RAILS_ENV=production bin/rails db:prepare
RAILS_ENV=production bin/rails server
```
