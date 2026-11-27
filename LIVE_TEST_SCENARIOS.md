# Payroll Platform — Live UI/API Test Matrix

## Scope

This document defines end-to-end scenarios for live testing of the React frontend and Rails JSON API. Execute scenarios as listed when dependencies require a specific role or state.

## Test environment

- Frontend: `http://localhost:5173`
- API: `http://localhost:3000`
- API health: `GET http://localhost:3000/up`
- API health: `GET http://localhost:3000/api/v1/health`
- Demo password: `Password123!`
- Demo accounts:
  - `superadmin@example.com` — Super Admin
  - `admin@example.com` — Admin
  - `hr@example.com` — HR
- No employee account is seeded; provision one for employee self-service scenarios.

## Seed reset

Before testing:

```bash
cd apps/api
bin/rails seed:profile:small
```

Profiles:

| Profile | Employee count |
|---|---:|
| Small | 1,000 |
| Medium | 5,000 |
| Large | 10,000 |

## Scenario categories

### 1. Authentication

| ID | Scenario | Steps | Expected result |
|---|---|---|---|
| AUTH-01 | Valid HR login | Sign in with HR credentials | Dashboard loads; HR navigation and organization context appear |
| AUTH-02 | Valid Admin login | Sign out, sign in with Admin credentials | Dashboard loads; Admin-only controls appear |
| AUTH-03 | Valid Super Admin login | Sign in as Super Admin | Organization selector and organization management appear |
| AUTH-04 | Invalid password | Submit wrong password | Visible error, no authenticated route |
| AUTH-05 | Unknown email | Submit unknown email | Visible error, no authenticated route |
| AUTH-06 | Missing fields | Submit blank email/password | Browser/native validation or inline error |
| AUTH-07 | Logout | Use logout control | Token removed; Login page appears |
| AUTH-08 | Reuse old JWT after logout/deactivation | Capture a valid token, deactivate the user or logout, reuse token | Unauthorized or account-inactive response |
| AUTH-09 | Direct route without login | Open protected route directly | Redirect to Login |
| AUTH-10 | Employee login | Provision and sign in with employee account | Redirect to Attendance; other modules unavailable |

### 2. Organization management

| ID | Scenario | Steps | Expected result |
|---|---|---|---|
| ORG-01 | Super Admin list organizations | Login Super Admin; open Organizations | Organizations, including ACME, display |
| ORG-02 | Super Admin create organization | Create unique US/IN/GB organization | Organization created and selectable |
| ORG-03 | Duplicate organization name | Create organization with existing name | Validation conflict |
| ORG-04 | Invalid country/currency | Submit 1-character country or 1-character currency | Validation error |
| ORG-05 | Admin cannot create organization | Login Admin; call or open create action | Forbidden |
| ORG-06 | HR cannot create organization | Login HR; call or open create action | Forbidden |
| ORG-07 | Admin scoped organization | Login Admin | Only own organization accessible |
| ORG-08 | Archive organization | Super Admin archives organization with no Super Admin user | Organization archived; removed from active dropdown |
| ORG-09 | Cannot archive organization containing Super Admin | Attempt archive organization with Super Admin assignment | Conflict |
| ORG-10 | Archive then restore/modify | Edit archived organization or include archived filter | Status and counts remain consistent |

### 3. User administration

| ID | Scenario | Steps | Expected result |
|---|---|---|---|
| USER-01 | Super Admin views all users | Open User access | All organization users display |
| USER-02 | Admin views organization users | Open User access as Admin | Only organization users display |
| USER-03 | HR cannot view users | Open URL or call API | Forbidden |
| USER-04 | Super Admin creates organization Admin | Create Admin for organization | User created with Admin role |
| USER-05 | Admin creates HR | Create HR in own organization | HR created |
| USER-06 | Admin creates Employee | Select active employee and create Employee login | Employee user linked to matching organization and employee |
| USER-07 | Admin cannot create another Admin | Submit Admin role | Conflict |
| USER-08 | Admin cannot manage another organization | Submit another organization ID | Forbidden |
| USER-09 | Employee user requires active matching employee | Use inactive or mismatched employee | Validation conflict |
| USER-10 | Duplicate email | Create existing email | Validation conflict |
| USER-11 | Update user role | Admin updates HR role details or Super Admin updates role | Role updates consistently |
| USER-12 | Deactivate own account | Attempt deactivate current user | Conflict |
| USER-13 | Deactivate other user | Deactivate HR/Employee user | User inactive; old JWT unauthorized |
| USER-14 | Reactivate user | Set active true through UI/API | User can authenticate again |
| USER-15 | Super Admin cannot be managed/deactivated | Use target Super Admin ID | Forbidden/not manageable |

### 4. Employee management

| ID | Scenario | Steps | Expected result |
|---|---|---|---|
| EMP-01 | Employee list pagination | Open Employees; use Next/Last/Page size | Correct page metadata and stable ordering |
| EMP-02 | Employee search | Search by employee number/name | Search applied before pagination |
| EMP-03 | Invalid pagination | Set page 0 or per_page 101 through API | Bad request `invalid_pagination` |
| EMP-04 | Create employee | Add employee with required fields | Employee created in selected organization |
| EMP-05 | Duplicate employee number | Create same number in organization | Conflict |
| EMP-06 | Same employee number in another organization | Create same number in another organization | Allowed if uniqueness is organization-scoped |
| EMP-07 | Invalid email/country code | Submit malformed email or 3-character country | Validation error |
| EMP-08 | Cross-org manager | Set manager from another organization | Validation conflict |
| EMP-09 | Update employee | Change designation/salary profile | JSON and detail page update |
| EMP-10 | Bank details update resets verification | Change verified bank field | Salary profile returns onboarding |
| EMP-11 | Verify bank profile by Admin | Verify complete bank profile | Status verified |
| EMP-12 | HR cannot verify bank profile | Call verification endpoint as HR | Forbidden |
| EMP-13 | Verify incomplete profile | Missing account number/IFSC | Conflict |
| EMP-14 | Separate employee | Deactivate/separate active employee | Status separated; user/account access blocked |
| EMP-15 | Separate twice | Separate already separated employee | Conflict |
| EMP-16 | Employee detail history | Open employee detail | Salary, payroll, payslip, and attendance sections load without N+1 |

### 5. Salary structures

| ID | Scenario | Steps | Expected result |
|---|---|---|---|
| SAL-01 | Create pending structure | Create future structure as HR | Status pending |
| SAL-02 | Basic/HRA exceed CTC | Submit invalid components | Validation conflict |
| SAL-03 | Negative components | Submit negative minor values | Validation conflict |
| SAL-04 | Admin approves structure | Approve pending structure | Status active |
| SAL-05 | HR cannot approve structure | Call approve as HR | Forbidden |
| SAL-06 | Effective date overlap | Approve structure overlapping active structure | Previous structure closed/inactivated |
| SAL-07 | Only pending structure editable | Attempt update active structure | Conflict |
| SAL-08 | Structure filtering/pagination | Filter employee/status and page | Correct page metadata |

### 6. Statutory policies

| ID | Scenario | Steps | Expected result |
|---|---|---|---|
| POL-01 | Create draft policy | Create policy with country and effective date | Draft created |
| POL-02 | Activate first policy | Activate draft | Status active |
| POL-03 | Activate overlapping policy | Create active overlap for same country | Conflict |
| POL-04 | Activate later policy | Effective later than existing policy | Existing policy archived with effective-to date |
| POL-05 | Edit draft policy | Update values | Saved |
| POL-06 | Only draft/edit behavior | Attempt edit active policy | Clarify and enforce business rule |
| POL-07 | Deactivate policy | Deactivate active policy | Archived |
| POL-08 | Delete draft/policy | Delete policy | Policy removed and audit event recorded |
| POL-09 | HR cannot manage policy | Create/update/deactivate/delete as HR | Forbidden |
| POL-10 | Super Admin cross-org edit | Edit policy across organization | Allowed |
| POL-11 | Invalid rates | Submit negative or >100% rates | Validation conflict |

### 7. Attendance

| ID | Scenario | Steps | Expected result |
|---|---|---|---|
| ATT-01 | Employee submits valid attendance | Employee posts current-month totals | Record pending, own employee ID |
| ATT-02 | Employee supplies another employee ID | Submit payload containing another employee ID | API ignores/does not use other employee |
| ATT-03 | Employee cannot view others | Get attendance list | Only own records |
| ATT-04 | Future period rejected | Submit next month or later | Conflict |
| ATT-05 | Invalid period format | Submit 2026/11 or November | Conflict |
| ATT-06 | Present + LOP > month days | Submit impossible totals | Validation conflict |
| ATT-07 | Duplicate resubmission | Resubmit rejected or pending attendance | Existing record updated/not duplicated |
| ATT-08 | Approved record cannot change | Employee resubmits approved attendance | Conflict |
| ATT-09 | Rejection without reason | HR rejects without review_notes | Conflict |
| ATT-10 | Reject then resubmit | HR rejects; Employee resubmits | Pending record, rejection cleared |
| ATT-11 | HR approves attendance | HR/Admin/Super Admin approves pending | Approved, not available to employee edit |
| ATT-12 | Attendance import | Import approved rows and unknown employee row | Accepted operation; valid row applied, invalid row reported |
| ATT-13 | Import future period | Import next month | Appropriate conflict/rejected record |
| ATT-14 | Poll background operation | Import/prepare/lock/settle; poll operation endpoint | queued/running/completed/failed status and resource ID |

### 8. Payroll preparation

| ID | Scenario | Steps | Expected result |
|---|---|---|---|
| PAY-01 | Prepare draft payroll | Create payroll run for current period | Background operation; run processing |
| PAY-02 | Missing salary structure | Active employee has no structure | Payroll item exception |
| PAY-03 | Missing statutory policy | Employee country has no policy | Payroll item exception |
| PAY-04 | Pending attendance | Employee attendance pending | Payroll item exception |
| PAY-05 | Rejected attendance | Attendance rejected | Payroll item exception |
| PAY-06 | Approved attendance | Approve attendance and recalculate | No exception; payable days match rule |
| PAY-07 | Default full-month attendance | No attendance record | Full month payable |
| PAY-08 | Pro-ration | Partial month attendance/payable days | Gross and HRA prorated consistently |
| PAY-09 | PF ceiling | Basic above ceiling | PF calculated to ceiling |
| PAY-10 | ESIC applicability | Profile applicable and gross under ceiling | ESIC deductions/employer cost calculated |
| PAY-11 | PT/TDS | Enable policy settings | Deductions and traces match policy |
| PAY-12 | Net gross minus deduction invariant | Inspect payroll item | Net = gross - employee deductions |
| PAY-13 | Payroll aggregates | Recalculate totals | Headcount, gross, deductions, employer cost, net consistent |
| PAY-14 | Duplicate run | Same organization/period/run type | Conflict |
| PAY-15 | Recalculate exception | Resolve source and recalculate | Exceptions removed, status draft |
| PAY-16 | Recalculate processing run | Attempt while processing | Conflict |
| PAY-17 | Submit draft | HR/Admin/Super Admin submits draft | Status submitted |
| PAY-18 | Submit exceptions | Attempt submit with exception items | Conflict |
| PAY-19 | HR cannot approve | HR approves submitted run | Forbidden |
| PAY-20 | Submitter cannot approve | Same Admin submits and approves | Conflict |
| PAY-21 | Super Admin can approve | Super Admin approves submitted run | Approved |
| PAY-22 | Lock approved run | Admin/Super Admin locks run | Locked, immutable payslip snapshots generated |
| PAY-23 | Lock draft/submitted run | Attempt lock before approval | Conflict |

### 9. Payslips and PDFs

| ID | Scenario | Steps | Expected result |
|---|---|---|---|
| PDF-01 | Payslip list pagination | Open Payslips | Page metadata and records load |
| PDF-02 | Filter by period | Filter period | Correct period only |
| PDF-03 | Payslip detail | Open payslip detail | Snapshot data and calculation trace display |
| PDF-04 | Payslip PDF download | Download PDF | Valid PDF header and attachment filename |
| PDF-05 | Unicode organization/employee | Seed or update Unicode name, lock payslip | PDF renders no encoding exception |
| PDF-06 | Older renderer replacement | Change renderer version and download | PDF regenerated |
| PDF-07 | Cached PDF | Download twice unchanged | Same version/checksum PDF data |
| PDF-08 | Organization/employee rename after lock | Rename source records, reopen locked payslip | Locked snapshots remain original |
| PDF-09 | Employee unauthorized payslip | Employee calls API | Forbidden/not found |

### 10. Payment batches

| ID | Scenario | Steps | Expected result |
|---|---|---|---|
| PAYM-01 | Create batch for locked run | Admin/Super Admin creates batch | Accepted operation |
| PAYM-02 | Duplicate batch | Create second batch | Conflict |
| PAYM-03 | Batch before lock | Create against draft run | Conflict |
| PAYM-04 | Missing verified bank details | Lock run and create batch | Missing-bank items created |
| PAYM-05 | Export CSV | Export generated batch | Correct CSV, formula-injection escaping, masked details |
| PAYM-06 | Mark batch paid | Pay with reference | Status paid; payroll run paid |
| PAYM-07 | Pay missing-bank batch | Mark batch paid before resolving details | Conflict |
| PAYM-08 | HR cannot create/export/pay | Call all endpoints as HR | Forbidden |
| PAYM-09 | Duplicate payment reference | Mark paid with duplicate/long reference | Validation or stored behavior |

### 11. Audit events

| ID | Scenario | Steps | Expected result |
|---|---|---|---|
| AUD-01 | Employee lifecycle event | Create/update/separate employee | Audit event recorded |
| AUD-02 | Payroll lifecycle event | Submit/approve/lock payroll | Correct actions and actor |
| AUD-03 | Attendance event | Submit/approve/reject attendance | Correct action and metadata |
| AUD-04 | Filter action | Filter `payroll_run.locked` | Only matching actions |
| AUD-05 | HR cannot view audit | Open Audit page/call API | Forbidden |
| AUD-06 | Super Admin cross-org filter | Filter organization ID | Only selected organization events |
| AUD-07 | Audit pagination | Page through audit events | Correct page metadata |

### 12. Background operations

| ID | Scenario | Steps | Expected result |
|---|---|---|---|
| JOB-01 | Operation queued | Create payroll/import/batch operation | Operation ID immediately returned |
| JOB-02 | Poll running/completed | Poll endpoint over time | Correct status transition |
| JOB-03 | Domain failure | Trigger invalid operation condition | failed status and user-safe domain message |
| JOB-04 | Unexpected failure | Stop Redis/database or inject failure | Operation failed with generic message; retry behavior documented |
| JOB-05 | Duplicate operation | Submit same resource operation twice | Conflict |
| JOB-06 | Cross-org operation access | Another organization user polls ID | Not found/forbidden |

### 13. Security and organization isolation

| ID | Scenario | Steps | Expected result |
|---|---|---|---|
| SEC-01 | Cross-org employee ID | Admin changes organization ID payload | Organization scoped or ignored |
| SEC-02 | Cross-org payroll ID | Admin/HR reads/updates another organization run | Not found/forbidden |
| SEC-03 | Cross-org payslip | Request another organization payslip | Not found/forbidden |
| SEC-04 | Cross-org user | Manage another organization user as Admin | Forbidden |
| SEC-05 | SQL/CSV/PDF input | Submit special characters or formula input | Escaped/validated safely |
| SEC-06 | Deactivated account | Reuse JWT after deactivate | Unauthorized |
| SEC-07 | Archived organization | Login user assigned to archived organization | Unauthorized |
| SEC-08 | Missing JWT | Call protected API without Authorization | Unauthorized |
| SEC-09 | Invalid JWT | Call with malformed/expired token | Unauthorized |

### 14. Performance and scale

| ID | Scenario | Steps | Expected result |
|---|---|---|---|
| PERF-01 | Small seed | Load 1,000 employees | UI and APIs remain responsive |
| PERF-02 | Medium seed | Load 5,000 employees | Pagination prevents full-table rendering |
| PERF-03 | Large seed | Load 10,000 employees | Employee list and payroll preparation remain usable |
| PERF-04 | Employee detail | Open one employee in large seed | Detail loads without N+1 queries |
| PERF-05 | Payroll preparation | Prepare 10,000 employees | Background operation completes and total is correct |
| PERF-06 | Payslip listing | Load many payslips | Paginated output and stable response |
| PERF-07 | Audit listing | Generate many audit events | Paginated output and recent ordering |

### 15. Live UI verification

| ID | Scenario | Steps | Expected result |
|---|---|---|---|
| UI-01 | Desktop layout | Use dashboard at desktop resolution | No overflow, broken routes, or inaccessible controls |
| UI-02 | Mobile layout | Resize to mobile width | Navigation, forms, tables, and dialogs remain usable |
| UI-03 | Loading state | Trigger slow operation | Loading/disabled state visible |
| UI-04 | Success state | Complete create/update/action | Success feedback and refreshed data |
| UI-05 | Error state | Trigger validation/403/404/conflict | Inline or app-level error text |
| UI-06 | Background operation notice | Start payroll/import/payment action | Pollable operation notice remains visible |
| UI-07 | PDF download | Use download control | Browser receives attachment |
| UI-08 | Browser console/network | Complete representative scenarios | No unhandled JS exception or unexpected 500 |
| UI-09 | Logout request | Sign out using the browser UI | Local auth state clears immediately; server returns 204 for a valid token and 401 for an invalid token |
| UI-10 | API origin consistency | Run frontend and API on different loopback hostnames | Configure `VITE_API_URL` consistently to avoid cross-host request failures |

## Execution status

### Live result summary

- Authentication: HR, Admin, and Super Admin login passed; invalid credentials returned 401.
- Organization scoping: Super Admin saw organizations; Admin saw organization-scoped users; HR was forbidden from users/audit.
- Seed and employee pagination: the 1,000-employee small profile loaded; employee page 2 with per_page 10 returned 200.
- Payroll: preparation completed with 1,000 employees and 1,000 payroll items; totals were consistent; HR submit passed; HR approve was forbidden; Admin approval passed.
- Payroll locking: lock operation completed and 1,000 locked payslips were generated.
- PDF: a real PDF downloaded successfully as 70,636 bytes with `%PDF` content.
- Payment batch: batch creation completed with 1,000 payable items and a total of 4,781,250,000 minor units.
- Employee self-service: login and own attendance access passed; payroll access was forbidden; future-period submission returned 409.
- Attendance rejection/resubmission: missing rejection reason returned 409; valid rejection 200; resubmission 201; approval 200.
- Browser: HR login, overview, employees, payroll navigation, payslip rows, PDF controls, and logout redirect were exercised.
- Known live-browser issue: the logout DELETE was reported aborted in browser automation, while direct API logout returned 204 for a valid token and 401 for an invalid token.

### Items not executed in this session

- Full Admin/Super Admin UI browser flows
- Mobile viewport sweep
- Bank export download
- Mark-paid workflow
- Cross-organization mutation probes beyond basic role checks
- Large 10,000-employee payroll operation
- Statutory-policy activation overlap UI
- Complete salary-structure approval UI
- Browser console/network capture across every route

## Execution log

| Run ID | Scenario | Tester | Result | Evidence | Notes |
|---|---|---|---|---|---|
| LIVE-001 | AUTH-01/02/03/04 | AI live test | Pass | 200 for HR/Admin/Super Admin; 401 invalid credentials | Tested at 127.0.0.1:3000 |
| LIVE-002 | ORG-07, USERS-02/03, AUD-05 | AI live test | Pass | Organizations 200; Admin users 200; HR users/audit 403 | Organization scope: 9 |
| LIVE-003 | EMP-01/02 | AI live test | Pass | 1,000 employees; employees page=2/per_page=10 200 | Small seed profile |
| LIVE-004 | PAY-01/12/13 | AI live test | Pass | Prepare completed; 1,000 items; net 4,781,250,000 minor | Operation 7 completed |
| LIVE-005 | PAY-17/19/20/21 | AI live test | Pass | HR submit 200; HR approve 403; Admin approve 200 | Submitter was HR, Admin approval permitted |
| LIVE-006 | PAY-22, PDF-04 | AI live test | Pass | Lock completed; 70,636-byte PDF, HTTP 200 | Operation 8 completed |
| LIVE-007 | PAYM-01/04 | AI live test | Pass | Batch completed; 1,000 payable items; 4,781,250,000 total minor | Operation 9 completed |
| LIVE-008 | UI-01/02/05/06 | AI live test | Partial | HR login, Employees, Payslips, and navigation verified | Browser logout showed aborted DELETE despite UI auth clearing |
| LIVE-009 | USER-06/07, ATT-01/03/05/09/10/11 | AI live test | Pass | Employee login 200; own attendance 200; payroll 403; future period 409; rejection 409/200; resubmit and approve 201/200 | Employee account EMP-00001 created by Admin |
