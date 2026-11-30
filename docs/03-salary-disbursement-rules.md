# 3. Salary and Disbursement Rules

## 3.1 Legacy salary concepts carried forward

The existing salary implementation establishes the following concepts:

- `SalaryInformation`: employee-specific PF, ESIC, salary-account, and bank fields.
- `SalaryStructure`: effective-dated CTC and appraisal, notice period, service agreement, basic, HRA, and status.
- `SalaryDisbursement`: monthly employee payroll record containing attendance/leave facts and salary totals.
- Organization-level monthly preparation.
- Appraised, pending, awaiting, and suspended salary summaries.
- Approved leave used for loss-of-pay and compensatory-off calculations.
- Prawn-based salary slip prototype.

## 3.2 Compensation structure

A salary structure should remain effective-dated and contain versioned components.

**Core fields**

- organization/legal entity;
- employee;
- CTC/total cost;
- currency;
- appraisal/effective date;
- next appraisal date;
- notice period;
- service agreement;
- basic amount or percentage;
- HRA amount or rule;
- earnings and deduction component template;
- status and approval metadata;
- appraisal note.

**Component model**

Use typed earning/deduction components rather than only basic/HRA:

- fixed recurring earnings;
- recurring deductions;
- statutory deductions;
- tax deductions;
- one-time earnings;
- one-time deductions;
- reimbursable or encashable amounts;
- employer-only contributions.

## 3.3 Legacy calculation behavior

The existing code provides a baseline formula set. It should be moved to a jurisdiction/policy engine and made auditable, but the current implementation must not be treated as legally authoritative.

### Calendar facts

- `month_days`: calendar days in the payroll month.
- `present_days`: in legacy code, month days + compensatory-off days - loss-of-pay days.
- `loss_of_pay_days`: sum of approved LeaveRequest days for the organization-specific LOP leave type.
- `compoff_days`: sum of approved LeaveRequest days for the organization-specific compensatory-off leave type.

The new application should preserve this in a configurable attendance resolver, but should also support joining dates, separation dates, partial-day leave, and weekends/holidays explicitly. The formula for payable days must be versioned by organization policy.

### Basic and HRA

Legacy:

- fixed basic = CTC × basic percentage, with rounding;
- fixed HRA = CTC - fixed basic;
- monthly basic = fixed basic ÷ month days × present days;
- monthly HRA = fixed HRA ÷ month days × present days.

Proposed:

- retain CTC, basic, and HRA values as components;
- calculate prorated earnings using a decimal monthly denominator and documented rounding mode;
- never modify the salary structure snapshot during payroll.

### Gross salary

Legacy gross = prorated basic + prorated HRA + incentive + leave encashment.

The new gross salary should be the sum of all taxable and non-taxable earnings according to the compensation and statutory policy. Advanced configuration should retain the legacy four sources plus future components.

### Employee and employer deductions

Legacy fields:

- employee PF;
- employer PF;
- employee ESIC;
- employer ESIC;
- employee professional tax;
- employee TDS;
- advance;
- incentive;
- leave encashment.

Correct accounting rule for the new system:

- `gross_salary = earnings only`;
- `employee_deductions = employee PF + ESIC + TDS + PT + advances + one-time employee deductions`;
- `net_salary = gross_salary - employee_deductions`;
- `employer_cost = gross_salary + employer contributions + employer tax/benefit costs`;
- employer contributions are informational/cost items and must not normally reduce employee net pay unless explicitly represented as a salary deduction.

## 3.4 Legacy statutory baseline

The following India-oriented logic existed and may serve as an initial reference policy only:

- PF salary: basic if basic is at or below 15,000; otherwise 15,000.
- Employee PF: 12% of PF salary.
- Employer PF: 12% of PF salary.
- ESIC gross: legacy employee gross when monthly gross is 21,000 or less, including HRA/basic and potentially leave encashment.
- Employee ESIC: 0.75% rounded.
- Employer ESIC: 3.25% rounded up.
- Professional tax: 0 below 18,750; 125 below 25,000; 167 below 33,333; otherwise 208, plus 4 in March under the legacy rule.
- TDS: annual gross × 12 less 50,000 standard deduction; progressive slabs of 5%, 20%, 30%, with a legacy additional 4% tax surcharge/cess calculation.

These values and thresholds require legal validation and effective dates. They must be configuration records, not hard-coded formulas.

## 3.5 Proposed payroll calculation pipeline

1. Resolve payroll policy and statutory policy effective on the period end date.
2. Resolve employee employment and salary structure effective date.
3. Resolve calendar, payable days, LOP, and compensatory off.
4. Calculate base earnings and prorated earnings.
5. Apply recurring and one-time earnings.
6. Apply statutory employee deductions.
7. Apply TDS/withholding policy.
8. Apply advances and custom deductions.
9. Calculate gross, employee deductions, net pay, and employer cost.
10. Run invariant checks.
11. Produce line-level calculation trace and source snapshot.
12. Store an immutable payroll item.

## 3.6 Invariants

- `basic + HRA + other earnings = gross salary` only if gross is fully componentized; retain a component table instead of relying on one aggregate.
- `gross - employee deductions = net`.
- `employer_cost = gross + employer-only contributions` under a configurable employer-cost model.
- Every payroll item has exactly one salary structure snapshot or an explicit final settlement basis.
- Sum of items reconciles to run totals.
- Any statutory value outside policy limits requires an exception or approved override.
- Recalculation produces identical output for identical immutable inputs.

## 3.7 Disbursement states

- `draft`: preparation in progress.
- `exceptions`: one or more items are invalid; run can be corrected.
- `submitted`: HR sends run for approval.
- `approved`: approver accepted totals.
- `locked`: calculations cannot be changed.
- `payment_file_generated`: bank/payment artifact created.
- `partially_paid`: some item references are paid.
- `paid`: all non-failed items are paid.
- `failed`: no/partial bank outcome with retry reason.
- `voided`: reversal run or administratively cancelled.

Every transition stores actor, timestamp, reason, prior state, new state, and optional request ID.

## 3.8 Rerun and correction rules

- A rerun creates a new run version or recalculates explicit draft items; approved/locked records are not mutated.
- A correction after payout creates an adjustment run.
- Retries for bank export are idempotent using a stable batch reference.
- Item payment status is independent of run status.
- A reversal is an additive accounting record, not deletion.

## 3.9 Legacy inconsistencies to resolve before implementation

- `payout!` is an empty stub.
- Salary month is stored as both string and enum data; use integer month or ISO period key.
- `disburst_at` is misspelled; use `disbursement_date` in the new schema.
- `employee_tds`, gross, deductions, and net use floats or integer approximations; use decimal minor units.
- Legacy salary preparation has hard-coded May/2024 admin actions and current-month cron behavior.
- Legacy PF/ESIC/PT/TDS formulas require policy validation and effective dates.
- Legacy payroll also incorrectly includes employer PF in `deducted_salary`; the new accounting model will keep employer contributions separate.
- Legacy status transition and payment persistence are incomplete.
- Legacy Prawn file is only a prototype and contains placeholder image paths.
