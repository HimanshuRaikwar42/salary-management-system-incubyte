# 2. Functional Blueprint

## 2.1 Modules

### A. Employee and organization management

- Organizations, legal entities, countries, locations, departments, divisions, and designations.
- Employee master, joining/confirmation/separation dates, reporting manager, and status.
- Employee employment scope for compensation and payroll eligibility.
- Organization-scoped 10,000-record bulk view with server-side filtering and pagination.

### B. Salary and statutory information

- One active salary profile per employee.
- Salary status: onboarding, verified, hold, or final settlement.
- PF applicability and PF number/UAN.
- ESIC applicability and UAN/ESIC number.
- Salary account and bank account name, number, IFSC, and account phone.
- Masked display and restricted export of account numbers and statutory identifiers.
- Verified change state and approver information.

### C. Salary structure and appraisal

- Effective-dated salary structure versions per employee.
- CTC and appraisal note.
- Appraisal date and next appraisal date.
- Notice period and service-agreement indicator.
- Fixed basic and basic percentage.
- Fixed HRA and HRA derivation value.
- Status: pending, active, inactive.
- Component configuration for future earnings/deductions.
- Appraisal schedule cards: pending, appraised, awaiting, suspended.

### D. Monthly payroll preparation

- Organization/period selection.
- Employee eligibility and structure lookup.
- Attendance and approved leave snapshot.
- Leave encashment, advance, incentive, and manual adjustment input.
- Batch preparation in background.
- Per-employee validation and exception state.
- Payroll summary and reconciliation.

### E. Approval and disbursement

- Draft and recalculation states.
- HR submission for review.
- Finance/authorized approver approval.
- Payroll lock and immutable item snapshot.
- Payment file generation and download.
- Bank reference, paid date, failure reason, and retry tracking.
- Final settlement workflow for separated employees.

### F. Payslips and reports

- Employee self-service payslip access.
- HTML/PDF payslip generation.
- Payroll register and bank advice.
- Deduction/statutory summaries.
- Period and organization summaries.
- Exception and unresolved-employee reports.
- CSV/XLSX export for approved reports.

### G. Administration

- Role and permission management.
- Organization scope assignment.
- Audit log and read history.
- Tax/statutory policy versioning.
- Integration configuration.
- Scheduled and on-demand payroll jobs.
- Import templates and import job status.

## 2.2 Primary workflows

### 2.2.1 Salary profile onboarding

1. Employee onboarding creates a blank salary profile.
2. HR edits bank/statutory/payment details and marks unverified items.
3. Required fields are validated according to applicability flags.
4. Optional separate approver verifies the profile.
5. Verified profile becomes eligible for payroll.
6. Every change is audited.

### 2.2.2 Salary structure/appraisal

1. HR creates a salary structure for an employee with appraisal and effective dates.
2. CTC and basic percentage are validated.
3. Fixed basic, HRA, and remaining components are calculated or displayed.
4. Structure is submitted and approved according to policy.
5. Only the version effective for the payroll date is selected.
6. Previous structure becomes inactive only after the new effective version is approved and activated.

### 2.2.3 Monthly payroll

1. HR selects organization and month/year.
2. System creates a payroll run in `draft` state.
3. System freezes or snapshots each eligible employee's structure and source totals.
4. Calculations run in batches and create payroll items.
5. Exceptions are listed rather than silently dropped.
6. HR adjusts approved variables and reruns invalid/changed items.
7. Reconciliation shows headcount and gross/net totals.
8. HR submits run.
9. Authorized approver validates and approves.
10. Run is locked and payment artifacts are created.
11. Finance records bank/payment status per employee.

### 2.2.4 Payslip delivery

1. Payslip is available only after payroll run reaches `paid` or the configured payslip-approved state.
2. Employee sees authorized data for their own payslip.
3. System generates PDF from immutable payroll item data.
4. Download and email actions are audited.

### 2.2.5 Separation/final settlement

1. Separation date activates suspended/final-settlement status.
2. Payroll excludes a normally active employee after the final settlement policy date unless a final settlement run is selected.
3. Final settlement calculates due salary, encashment, deductions, advances, notice-period adjustments, and variable pay per policy.
4. Separate approval and disbursement lifecycle protects the final settlement amount.

## 2.3 Employee eligibility exclusions

The legacy system excludes Administration department and contract office status from pending structure setup. The new system should replace hard-coded department names with explicit configurable eligibility rules because names are not stable identifiers.

Initial default policy:

- active, confirmed or policy-eligible employee;
- current organization match;
- verified salary information;
- valid effective salary structure;
- not normally excluded by employment type;
- separated employees included only in a final settlement run.

## 2.4 Screen and feature inventory

- Executive dashboard: monthly payroll, gross/net totals, year trends, employee count, exceptions.
- Employees: search, organization/department filters, salary-profile status, structure status.
- Salary profiles: personal payment details and statutory applicability.
- Salary structures: effective timeline, appraisal data, components, status and approvals.
- Payroll runs: period, state, totals, exception counts, timestamps, approvers.
- Payroll run detail: searchable employee records, earnings, deductions, net pay, source totals.
- Payroll exceptions: missing structure/profile/attendance/statutory values.
- Payslips: employee and period with PDF download.
- Reports: statutory register, tax/PT/PF/ESIC summaries, payment register.
- Audits: actor, entity, before/after snapshot, reason, timestamp and IP/request id.

## 2.5 Business rules

- A payroll item must reference the exact salary structure version used for calculation.
- The structure effective interval must contain the payroll period date.
- Only one current structure may be active for an employee at a time.
- A run period cannot have duplicate employee items in a normal payroll run.
- Employee net pay never appears as negative unless policy permits a carried receivable.
- Recalculation cannot alter a locked run.
- Corrections create a new payroll run or adjusted run, not silent edits.
- Deleted employees remain available through immutable historical references.
- Sensitive bank and statutory fields require field-level authorization and masked display.
