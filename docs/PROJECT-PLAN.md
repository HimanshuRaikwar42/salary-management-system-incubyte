# Project Plan Summary

## Build

Create a Ruby on Rails salary/payroll application for 10,000 employees that serves its React UI and JSON API from one app. Preserve the existing salary concepts while replacing unstable, float-based, hard-coded implementation behavior with effective-dated policies, immutable payroll snapshots, approvals, and auditable payment records.

## Current evidence

- Assessment: 10,000 employees, HR manager, React/Next.js UI, Rails backend, relational database, seed, deployed/demo, tests, AI process artifacts.
- Existing salary application: salary information, salary structures, monthly disbursements, LOP/com-off logic, PF/ESIC/PT/TDS, administrative screens, scheduled jobs, and PDF slip prototype.

## Major documents

- Functional and non-functional requirements.
- Module and workflow blueprint.
- Legacy formulas, statutory baseline, and proposed policy engine.
- Database entities, constraints, migration and indexing plan.
- Rails API, React frontend, background jobs, and security model.
- Security, operations, testing and observability.
- Delivery roadmap and future enhancements.
- Legacy-to-new carry-forward matrix.

## Recommended MVP sequence

Foundation → compensation → payroll engine → approvals/disbursement → reporting/deployment → pilot/cutover.

## Current project status

The application has progressed beyond the original blueprint: the Rails API and React frontend are implemented as sibling components in the `salary-management-system` project. This plan remains a delivery and future-hardening reference; consult the [user and operations guide](./USER-GUIDE.md) for current workflows and setup instructions.
