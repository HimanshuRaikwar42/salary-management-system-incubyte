# 1. Requirements

## 1.1 Goal

Build an end-to-end employee salary management platform for ACME's HR organization. The system will support an organization with 10,000 employees, potentially spread across multiple countries and legal entities, and allow users to understand and manage how employee pay is composed and disbursed.

## 1.2 Primary persona

**HR Manager**

Needs to:

- view and manage employee salary profiles;
- create, update, and approve compensation changes;
- prepare, validate, approve, and release a monthly payroll;
- identify missing bank, statutory, or leave/attendance data;
- understand gross payroll, deductions, employer contributions, and net pay;
- answer HR/finance questions by employee, department, organization, country, and period;
- download payslips, payroll registers, and payment files;
- recover or audit historical decisions.

## 1.3 Secondary personas

- **Payroll Administrator:** prepares and recalculates payroll, corrects source data, and submits payroll for approval.
- **HR Operations:** maintains employee, bank, PF/UAN/ESIC, and compensation information.
- **Payroll Approver/Finance:** validates totals, reviews exceptions, and authorizes disbursement.
- **Employee:** views own payslip and salary/payment details where permitted.
- **System Administrator:** manages organizations, users, roles, integrations, and policies.
- **Auditor:** has read-only access to payroll records, snapshots, changes, and approvals.

## 1.4 Scope

### Employee compensation

- Employee identity and organization/department/location mapping.
- Bank and payment account details.
- Salary-account designation.
- PF applicability and PF/UAN number.
- ESIC applicability and ESIC/UAN number.
- Salary status: onboarding, verified, hold, or final settlement.
- Effective-dated compensation structures.
- CTC, basic, HRA, special earnings, deductions, incentives, and encashments.
- Appraisal date, next appraisal date, notice period, and service agreement.
- Import/export and bulk operations with validation previews.

### Payroll cycle

- Select organization and payroll period.
- Find an eligible salary structure for each employee on the payroll effective date.
- Import approved leave and attendance information.
- Produce an immutable payroll run and employee pay records.
- Apply LOP, compensatory off, incentives, leave encashment, and advances.
- Calculate gross salary, employee deductions, employer contributions, and net salary.
- Review totals and exceptions.
- Lock a version after approval.
- Generate bank/payment files and mark payment outcomes.
- Generate payslips and reports.

### Reporting and analytics

- Monthly payroll summary.
- Headcount and salary coverage.
- Gross-to-net reconciliation.
- PF, ESIC, professional tax, TDS, and statutory summaries.
- Department/location/organization comparisons.
- Pending salary structures and appraisal schedules.
- Suspended/on-separation employees.
- Payroll exceptions and approval status.
- Export to CSV/XLSX/PDF.

## 1.5 Functional acceptance criteria

1. 10,000 employees can be seeded deterministically and displayed without degrading critical list pages.
2. An HR user can maintain the salary information and effective-dated structures of an authorized employee.
3. A payroll run can be prepared for an organization and period exactly once unless explicitly rerun.
4. Payroll preparation snapshots source data and salary structures, and does not silently change approved calculations.
5. Every run has draft, review, approval, locked, payment, and failed/void states and a complete action audit.
6. Net pay is gross pay less employee deductions; employer contributions are reported separately.
7. Payslips include earnings, deductions, employer costs where policy allows, payment details, and period totals.
8. Unauthorized users cannot view or modify employee data outside their organization or role scope.
9. Money calculations are deterministic and do not use binary floating-point values.
10. Core calculations and workflow actions have unit and integration test coverage.

## 1.6 Deliberate exclusions

- Live payment initiation or guaranteed bank settlement in the MVP.
- Automated statutory filing in every country.
- Complete benefits, expenses, bonuses, variable comp, or equity administration.
- Full local tax counsel and current legal advice. Rules are configurable and require jurisdictional approval.
- Payroll accounting journal integration as a hard-coded MVP dependency.
- Attendance source-system creation. The MVP consumes approved attendance summaries.

## 1.7 Assumptions

- One organization is a tenant boundary for normal user access.
- A country-specific payroll policy can be selected for each organization/legal entity.
- Attendance and leave systems expose approved monthly totals.
- The MVP uses a relational database and Redis/background jobs.
- A bank file is an export artifact that a finance user submits through a bank provider.
- Employees and bank details are sensitive personal data and require masking in lists and exports.

## 1.8 Non-functional targets

- API response for list/detail reads: p95 under 500 ms for normal HR queries.
- Payroll preparation: process 10,000 employees as a resumable background job.
- Supports concurrent reads during preparation, with no partial public run state.
- Database transactions protect run creation and individual item updates.
- Audit retention follows organizational policy; operational baseline is at least seven years.
- RPO: 24 hours; RTO: 4 hours for an MVP production deployment.
- Encryption in transit and at rest, secretless application configuration, and least-privilege database access.
