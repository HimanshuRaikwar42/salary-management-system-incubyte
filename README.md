# Salary Management System

An organization-scoped payroll application implemented as one Ruby on Rails app. Rails serves the React + TypeScript UI and provides the JSON API.

## Project structure

```text
salary-management-system/
├── app/          # Rails controllers, models, jobs, and services
├── config/       # Rails configuration and routes
├── db/           # Schema, migrations, and seed data
├── frontend/     # React + TypeScript source and Vite build config
├── docs/         # User, architecture, and operations documentation
├── public/ui/    # Generated React build served by Rails (not committed)
└── package.json  # Frontend build/lint and Rails test/server commands
```

`/` serves the React application, `/api/v1` serves the Rails API, and `/up` is the Rails health check. In development, Vite provides hot reload and proxies API requests to Rails; production runs the compiled UI through the Rails app.

## Quick start

Requirements: Ruby 3.4.1, Bundler, Node.js 22+, npm, and Redis for background jobs.

Install dependencies and prepare the database:

```bash
bundle install
bin/rails db:prepare
npm --prefix frontend ci
```

Run the full development stack—Redis, Sidekiq, Rails, and Vite—with one command:

```bash
bin/dev
```

Open `http://localhost:5173/ui/` for the Vite UI; Rails serves the API at `http://localhost:3000`. If local Redis is not already running, `bin/dev` starts it and shuts it down when you stop the command with Ctrl+C. If you use a custom `REDIS_URL`, that Redis server must already be running. If Rails is already responding on port 3000, the launcher reuses it without trying to start a second server.

To instead build the UI and serve it with the API from Rails:

```bash
npm run web:build
bin/rails server
```

The application is available at `http://localhost:3000`.

## Useful commands

```bash
npm run web:build
npm run web:lint
npm test
```

See the [user and operations guide](docs/USER-GUIDE.md), [documentation index](docs/ARCHITECTURE-OVERVIEW.md), and [Rails API guide](docs/RAILS-API.md) for seed profiles, demo accounts, workflows, limitations, and deployment configuration.

Do not use the development demo accounts or seeded bank details in production. Review the [security and operations guidance](docs/06-security-operations-and-quality.md) and validate statutory calculations with qualified local payroll professionals before go-live.
