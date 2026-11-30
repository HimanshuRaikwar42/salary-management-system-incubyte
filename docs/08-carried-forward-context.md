# 8. Legacy-to-New Carry-Forward Matrix

| Legacy context | Existing behavior | Proposed destination | Migration/action |
|---|---|---|---|
| Employee | Employees belong to organizations and may have managers | Employee master | Import identity, organization, office, and manager references |
| SalaryInformation | PF/ESIC, UAN, bank account, status | salary_profiles | Import and encrypt sensitive values |
| SalaryStructure | Effective appraisal date and CTC/basic/HRA | salary_structures + components | Map appraisal dates to effective intervals |
| SalaryDisbursement | Monthly employee totals and status | payroll_runs + payroll_items + lines | Import as legacy snapshot, recalculate only under cutover validation |
| LeaveRequest | Approved LOP/com-off days | attendance/leave snapshot | Consume approved leave totals in the payroll period |
| AttendanceDetail | Punch and attendance information | external/attendance snapshot | MVP consumes approved monthly attendance facts |
| Separation | Separation and final settlement fields | final settlement workflow | Create explicit settlement run and policy |
| ActiveAdmin | Server-rendered salary screens | React payroll screens | Replace only UI; retain domain rules as services |
| CanCanCan/roles | Role-permitted resource operations | Pundit policies/RBAC | Re-map organization and field-level scope |
| Sidekiq cron | Monthly organization disbursement creation | scheduled resumable payroll job | Remove hard-coded month/year and make organization opt-in |
| Prawn salary slip | Placeholder HTML/PDF prototype | immutable payslip generator | Build PDF from payroll item snapshot |
| CSV seeds/import | Partial salary seed/import methods | bulk import, preview, commit, audit | Add validation and reconciliation |
| Float salary fields | Approximate money and calculations | integer minor units or decimal/numeric | Convert and test with exact vectors |
| Hard-coded PT/TDS/PF/ESIC | India-specific in model methods | effective-dated statutory policies | Requires jurisdictional review |
| Payout stub | No actual payment outcome implementation | payment batch and item ledger | Exclude direct bank integration from MVP |
| `disburst_at` | Misspelled field | `disbursement_date` | Migration alias, then remove legacy name |
| `pending/active/inactive` structure status | after-create makes latest active | approval/effective-date state | Separate approval state from effective status |

## 8.1 Features retained

- organization-level salary management;
- salary profile and bank/statutory fields;
- appraisal CTC and fixed basic/HRA;
- notice-period/service-agreement fields;
- monthly disbursement records;
- PF/ESIC/PT/TDS/employer contributions;
- LOP and compensatory-off;
- incentive, advance, and leave encashment;
- gross/deducted/net salary;
- pending/appraised/awaiting/suspended views;
- payroll status and archived records;
- role-scoped screens;
- CSV-style export and payroll reporting;
- payslip document generation.

## 8.2 Features corrected or added

- exact money arithmetic;
- immutable effective-dated payroll items;
- approval and lock states;
- payment status and retries;
- 10,000-employee job scale;
- multi-country policy engine;
- React frontend;
- JSON API;
- audit and state transition logs;
- field-level sensitive data protection;
- complete test suites;
- final settlement and correction runs;
- reconciliation dashboards;
- deterministic seed/import behavior;
- real API and worker monitoring.
