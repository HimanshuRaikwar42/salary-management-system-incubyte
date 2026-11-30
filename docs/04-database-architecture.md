# 4. Database Architecture

## 4.1 Technology

- PostgreSQL recommended for relational integrity, JSONB snapshots, generated/corrected reports, and indexing at 10,000+ employee scale.
- Rails ActiveRecord models and migrations.
- Money represented in minor units (integer) plus ISO currency code; or PostgreSQL numeric (decimal) with explicit precision/scale. Integer minor units are preferred for exact arithmetic in application code.
- Soft deletion only for user-facing accidental deletion; historical salary/payroll rows remain logically archived and immutable.

## 4.2 Core entities

### organizations

- id, name, legal_name, country_code, default_currency, timezone, status, timestamps.
- One legal organization may contain departments and locations.

### employees

- id, organization_id, employee_number, employee status, user link, manager_id, joining_date, confirmation_date, separation_date, timestamps.
- Existing names and office information remain in separate or normalized tables.

### salary_profiles

Carries forward `SalaryInformation`.

- employee_id, status, PF applicability, PF number/UAN, ESIC applicability, ESIC/UAN number, salary-account flag, bank account name, account number, IFSC/branch, account phone, verified_at/by, timestamps.
- Unique active profile per employee.
- Encrypted or tokenized sensitive values and masked view fields.

### salary_structures

Carries forward `SalaryStructure`.

- employee_id, organization_id, status, effective_from, effective_to, appraisal_date, next_appraisal_date, notice_period, service_agreement, CTC amount/minor unit, CTC currency, basic amount/percentage, HRA amount/rule, appraisal_note, approved_at/by, source/version, timestamps.
- Exclude overlapping active/effective intervals by validation and database constraints.

### salary_structure_components

- salary_structure_id, component_code, component_type (`earning`, `deduction`, `employer_contribution`), calculation_rule, amount, percentage, taxable, statutory, priority, timestamps.
- Enables extensibility beyond basic/HRA.

### payroll_policies

- organization_id, country_code, name, effective_from, effective_to, payable-day rule, rounding rule, config JSONB, timestamps.

### statutory_policy_versions

- organization/policy id, jurisdiction code, rule key, effective_from/to, version, config JSONB, approved_at/by.
- Configuration examples: PF thresholds/rates, ESIC thresholds/rates, PT slabs, TDS/slabs, leave encashment, currency.

### leave_attendance_snapshots

- organization_id, employee_id, period_id, source, month calendar days, payable days, LOP days, compensatory-off days, attendance exceptions, source reference, fetched_at, payload JSONB.
- Payroll run source snapshot must reference this immutable record or snapshot.

### payroll_runs

- organization_id, period_id, status, run_type (`regular`, `final_settlement`, `correction`), source snapshot id, created_by, submitted_by, approved_by, locked_at, totals (headcount/gross/deductions/employer_cost/net), timestamps.
- Unique organization/period/run_type except for explicit correction/adjustment runs.

### payroll_items

- payroll_run_id, employee_id, salary_structure_id/version, status, calendar days, payable days, LOP, comp-off, gross minor unit, employee deductions, employer cost, net pay, currency, calculation trace JSONB, source snapshot JSONB, disbursement date, timestamps.
- One employee item per normal run.
- Store every earning/deduction component on item lines.

### payroll_item_lines

- payroll_item_id, component_code, component_type, description, basis, amount/minor units, quantity, taxable, statutory code, calculation trace, timestamps.

### advances and variable adjustments

- employee_id, organization_id, period_id, type, amount, currency, approved_by, status, source reference, timestamps.
- Encashes, incentives, advances, and one-time deductions should use this ledger rather than free-form spreadsheet fields.

### payment_batches and payment_items

- batch reference, payroll run reference, organization, export format, status, generated_at/by, bank/provider reference.
- payment item: employee/salary profile snapshot, amount, currency, account snapshot, status, processed_at, provider reference, failure code/reason, idempotency key.

### payslips

- payroll item id, document status, PDF storage key, checksum, generated_at, sent_at, view count/action audit link.

### audit_events

- organization_id, actor id/type, subject type/id, action, reason, before/after JSONB, request ID, IP, timestamp.
- Append-only for payroll and salary changes.

### approvals and state transitions

- approvable entity, from_state, to_state, actor, reason, timestamp, request id.
- Append-only transition ledger.

## 4.3 Indexes

- salary structures: `(employee_id, effective_from, effective_to)` and `(organization_id, status, effective_from)`.
- payroll runs: `(organization_id, period_id, run_type, status)`.
- payroll items: `(payroll_run_id, employee_id)`, `(employee_id, period_id)`, `(status)`.
- leave attendance: `(organization_id, employee_id, period_id)`.
- audit events: `(organization_id, subject_type, subject_id, created_at)` and `(actor_id, created_at)`.
- payment items: `(batch_id, status)`, `(idempotency_key)` unique.

## 4.4 Constraints and consistency

- Foreign keys on all entity relationships.
- Unique employee number within organization.
- Unique active profile per employee.
- Unique employee item per run for normal payroll.
- Check constraints for non-negative workdays and valid date intervals.
- PostgreSQL exclusion constraint or application transaction preventing overlapping effective salary structures.
- Use transactions for run state transitions and batch item publication.
- Soft deleted rows must not participate in active uniqueness constraints; partial indexes should be used.

## 4.5 Migration strategy from the existing application

- Create employees and organizations in the new database or import through an integration job.
- Import latest `SalaryInformation` with sensitive values re-encrypted at rest.
- Import `SalaryStructure` as effective-dated structures using appraisal dates and next appraisal dates.
- Import historical `SalaryDisbursement` as read-only legacy records, separately or as migration source snapshots.
- Add a migration batch ID and legacy row ID to all imported entities.
- Recalculate a sample of historical payrolls to identify expected differences, while preserving original imported totals.
- Reconcile imported headcount, CTC, gross, deductions, net, and PF/ESIC totals before cutover.

## 4.6 Seed data

- Seed at least 10,000 employees deterministically.
- Generate distributed organizations/countries/currencies/departments and salary profiles.
- Seed salary structures at effective dates and a few appraisal events.
- Seed regular, exception, and final settlement histories.
- Keep seeds deterministic under a fixed seed key and use factories/fakers for local randomized test data.
