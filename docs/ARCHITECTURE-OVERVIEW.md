# Salary Management System — Documentation Index

## Purpose

This directory contains the product, architecture, payroll rules, operations, and roadmap documentation for the running application. The application is one Ruby on Rails app that serves a React + TypeScript UI and JSON API from the same origin.

## Existing context reviewed

- `Salary Management Assessment- Candidates.pdf`: product goal, user persona, 10,000-employee scale, React/Next.js frontend, Rails or comparable backend, relational database, seed data, deployment/demo, tests, and commit history expectations.
- Existing application: employee, organization, office, leave, attendance, separation, role/permission, administration, and salary functionality.
- Existing salary domains: `SalaryInformation`, `SalaryStructure`, `SalaryDisbursement`, salary seed/import logic, salary detail screens, cron preparation, and a Prawn salary-slip prototype.

## Documentation map

1. [Requirements](./01-requirements.md)
2. [Functional Blueprint](./02-functional-blueprint.md)
3. [Salary and Disbursement Rules](./03-salary-disbursement-rules.md)
4. [Database Architecture](./04-database-architecture.md)
5. [API and Frontend Architecture](./05-api-and-frontend-architecture.md)
6. [Security, Operations, and Quality](./06-security-operations-and-quality.md)
7. [Roadmap and Future Enhancements](./07-roadmap-and-future-enhancements.md)
8. [Legacy-to-New Carry-Forward Context](./08-carried-forward-context.md)

Additional resources: [project plan](./PROJECT-PLAN.md), [user and operations guide](./USER-GUIDE.md), and [diagrams](./diagrams/).

## Proposed result

A multi-tenant, audit-friendly payroll workspace that lets authorized HR users:

- maintain employee compensation, statutory settings, and bank/payment details;
- configure effective-dated salary structures and appraisal changes;
- produce monthly payroll drafts from attendance and approved leave data;
- review gross, employee deductions, employer costs, and net pay;
- run approval gates and payment/bank export workflows;
- generate downloadable payslips and statutory reports;
- answer organizational payroll questions through dashboards and exports.

## Deliberate MVP exclusions

The application does not implement direct real-time bank integration, automated tax filing, benefits/stock administration, a complete global tax engine, or a full general-ledger integration. Those features require integrations or future phases.

## Key implementation principles

- Effective-dated immutable payroll decisions.
- Decimal or minor-unit money types; no binary floating-point salary storage.
- Country/configurable statutory rules rather than hard-coded conditions.
- Multi-tenant organization scoping on every payroll query.
- Draft → validation → approval → locked → paid lifecycle.
- Immutable audit trail for salary and payroll changes.
- Idempotent jobs and explicit rerun controls.
- 10,000-employee-scale bulk processing with paginated APIs and background jobs.
