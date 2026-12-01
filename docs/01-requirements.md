# Product Requirements: Salary Management System

## Goal and persona

Help ACME's HR Manager replace spreadsheet-based salary administration with a
web application that manages compensation and payroll for up to 10,000 employees
across countries. HR should be able to maintain employee pay data, run payroll,
resolve exceptions, and explain gross pay, deductions, employer costs, and net
pay for a given employee and pay period.

## MVP scope

- Search, paginate, and maintain organization-scoped employee records and
  payroll profiles, including effective-dated salary structures.
- Configure country-specific statutory policies and import or review monthly
  attendance records used by payroll.
- Prepare payroll asynchronously; show calculated totals and exceptions; allow
  authorized users to recalculate and submit a run for approval.
- Enforce approval and lock steps before generating payslips and payment
  batches. Export a bank CSV and record a manual payment reference; do not
  initiate a bank transfer.
- Provide role-based access for Super Admin, Admin, HR, and Employee users,
  organization boundaries, and audit events for important changes.
- Seed repeatable demo data at 1,000, 5,000, and 10,000 employee sizes.

## Deliberate exclusions

- **Live bank payments or settlement guarantees:** require provider contracts,
  credentials, reconciliation, and operational controls; the MVP exports a
  payment file and records a manual outcome.
- **Automated statutory filings or a universal tax engine:** rules vary by
  jurisdiction and require qualified local review. Policies are configurable;
  this software is not legal or tax advice.
- **Benefits, equity, expenses, advanced variable compensation, and accounting
  journal integrations:** these are separate product domains and are not
  required to validate the core salary-to-payroll workflow.
- **Building an attendance system:** the MVP accepts monthly attendance
  submissions/imports rather than replacing source timekeeping products.
- **XLSX reporting and arbitrary analytics:** prioritize core payroll totals,
  exceptions, payslips, and CSV payment export before a general reporting
  platform.
- **Production deployment or a recorded demo as part of application behavior:**
  these are submission/delivery artifacts and must be provided for the chosen
  hosting environment separately.

## Acceptance and quality

- The 10,000-employee seed profile completes repeatably without deleting
  unrelated organizations.
- Lists are paginated; organization and role authorization is enforced by the
  API, not only by frontend navigation.
- Payroll totals use integer minor currency units; net pay equals gross pay
  less employee deductions, with employer costs tracked separately.
- Payroll and payslip records retain the inputs/results needed to explain a
  locked run, and important access or state changes are auditable.
- Automated model, request, and service tests cover core calculations,
  authorization, and workflow transitions; CI runs the test and frontend build
  checks.

## Assumptions and limitations

- Organization is the tenant boundary for non-Super-Admin accounts.
- Payroll uses configured effective-dated country policies and approved
  attendance data; policy correctness must be confirmed by local payroll
  specialists before production use.
- SQLite is used for local development and tests; production configuration
  expects PostgreSQL and Redis-backed background processing.
- The 10,000-record seed demonstrates dataset scale, not a measured latency or
  throughput guarantee. Performance targets require a production-like
  deployment and repeatable load tests.
