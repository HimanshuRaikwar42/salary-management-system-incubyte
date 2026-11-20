# Payroll Platform

A separate React.js and Ruby on Rails payroll application based on the technical and functional blueprint.

## Structure

- `apps/api`: Ruby on Rails API
- `apps/web`: React + TypeScript frontend

## Development

```bash
# API
cd apps/api
bin/rails db:create db:migrate
bin/rails server

# Frontend
cd apps/web
npm run dev
```

The application is developed in incremental commits and is independent of the existing salary application.
