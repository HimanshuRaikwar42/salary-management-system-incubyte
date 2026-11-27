# Manual QA: Single-country and multi-country payroll

**Prepared:** 2026-11-24
**Purpose:** Create fresh test organizations and verify country-based payroll policy selection, attendance, salary calculation, approval, payslips, and background processing.

> **Use test organizations only.** The policy inputs below are QA fixtures, not a payroll-compliance configuration. Confirm applicable law with qualified payroll/tax professionals before using this system for real payroll. Statutory rates, tax years, eligibility, state rules, and wage bases can change.

## 1. Important terms

These are different values:

| Meaning | Example for India | Meaning in this application |
|---|---|---|
| Country code (ISO 3166-1 alpha-2) | `IN` | Organization and employee country/jurisdiction identifier |
| Currency code (ISO 4217) | `INR` | Organization default and salary-structure currency |
| Currency symbol | `₹` | Presentation only; not a country or a tax rule |

Use `IN` for India, `US` for the United States, and `AU` for Australia. Do not enter `INR` in a country-code field.

Payroll preparation currently selects the statutory policy using **the employee's country code**, the organization, and the payroll period. It selects salary amounts/currency from that employee's effective salary structure. The organization's country is a fallback if the employee country is blank.

## 2. Current application boundaries to know before testing

1. **The salary-structure form forces the organization default currency.** It does not currently let HR choose a separate currency per employee. An organization with default `INR` will create INR salary structures in the UI for all its employees; an organization with default `USD` will create USD structures for all its employees.
2. **Payroll totals are not currency-aware.** The run summary adds the minor-unit amounts from every employee as if they were one currency. Do not treat a mixed-currency run's combined gross/net totals as meaningful.
3. **Payment batches use the organization's default currency**, even though an employee's payroll item can carry another currency. Payment export is currently an India/NEFT-oriented workflow. Do not lock or mark paid a mixed-currency run as if it were a supported consolidated payment.
4. The statutory-policy model only has simple percentage/ceiling/flat-amount fields for **PF, ESIC, professional tax (PT), and flat-rate TDS**. It does not calculate full national tax tables, tax credits/rebates, filing status, residency, state/local taxes, or the full statutory wage bases.
5. Country-specific policy matching can be tested now. Full legally accurate payroll for US or Australian employees cannot be validated with this model.

Treat the mixed-currency and full statutory-compliance checks below as **known gaps**, not passing tests. A proper implementation needs an explicit per-salary currency selector, currency-safe run totals/payment batching or conversion policy, and jurisdiction-specific tax calculation.

## 3. Fresh test setup

Use a new organization for each scenario. Choose an HR user for data entry and a separate admin user for approving salary structures, policies, and payroll. Use a disposable period such as **December 2026** (`2026-12`); it has 31 calendar days.

### Organization A — India-based company with employees in three countries

Create:

| Organization field | Value |
|---|---|
| Name | `QA India Multi-Country 2026` |
| Country code | `IN` |
| Default currency | `INR` |
| Time zone | `Asia/Kolkata` (if requested) |

Create the following active employees. Enter the country code on each employee exactly as shown.

| Employee number | Name | Country | Department |
|---|---|---:|---|
| `QA-IN-001` | Asha India | `IN` | Engineering |
| `QA-US-001` | Sam United | `US` | Engineering |
| `QA-AU-001` | Alex Australia | `AU` | Engineering |

Create and approve these monthly salary structures. In the current UI their currency will all be INR because the organization default is INR; that is intentional for the **country-routing-only** test and does not imply these employees should really be paid in INR.

| Employee | Currency created by UI | Monthly CTC | Basic | HRA |
|---|---:|---:|---:|---:|
| `QA-IN-001` | INR | 60,000.00 | 30,000.00 | 15,000.00 |
| `QA-US-001` | INR | 60,000.00 | 30,000.00 | 15,000.00 |
| `QA-AU-001` | INR | 60,000.00 | 30,000.00 | 15,000.00 |

Salary structures begin as **pending**. Have an admin approve each one so it is effective for `2026-12`.

### Organization B — US-based company with employees in three countries

Create:

| Organization field | Value |
|---|---|
| Name | `QA US Multi-Country 2026` |
| Country code | `US` |
| Default currency | `USD` |
| Time zone | `America/New_York` (if requested) |

Create these active employees:

| Employee number | Name | Country |
|---|---|---:|
| `QB-US-001` | Taylor United | `US` |
| `QB-IN-001` | Isha India | `IN` |
| `QB-AU-001` | Jordan Australia | `AU` |

For the country-routing test, enter monthly structures in the UI:

| Employee | Currency created by UI | Monthly CTC | Basic | HRA |
|---|---:|---:|---:|---:|
| `QB-US-001` | USD | 6,000.00 | 3,000.00 | 1,500.00 |
| `QB-IN-001` | USD | 6,000.00 | 3,000.00 | 1,500.00 |
| `QB-AU-001` | USD | 6,000.00 | 3,000.00 | 1,500.00 |

Approve each structure. This scenario checks that the employer's `US` country does **not** make all three employees use the US policy. The UI-created salary structures are all USD because that is organization B's default.

## 4. Create test statutory policies

In **Statutory Policies**, create one draft per country for each organization, then have an admin activate them. Policies are organization-scoped: create `IN`, `US`, and `AU` policies separately under organization A and again under organization B.

Use `2026-01-01` as **Effective from**, leave **Effective to** blank, and use unique names such as `QA IN routing 2026`, `QA US routing 2026`, and `QA AU routing 2026`. They will therefore apply to the December 2026 run.

### India policy — arithmetic fixture for the app's simple PF implementation

Enter for organization A's `IN` policy:

| App field | QA value |
|---|---:|
| Country code | `IN` |
| PF enabled | Yes |
| PF employee rate | 12 |
| PF employer rate | 12 |
| PF wage ceiling | 15,000.00 in the organization's default currency |
| ESIC enabled | No |
| PT enabled | No |
| TDS enabled | No |

For employee `QA-IN-001`, set the salary-profile **PF applicable** flag to Yes. The app's calculation fixture should then yield:

- Gross: INR 30,000 + INR 15,000 = **INR 45,000.00**
- Employee PF: 12% × min(INR 30,000 basic, INR 15,000 ceiling) = **INR 1,800.00**
- Net: INR 45,000 − INR 1,800 = **INR 43,200.00**
- Employer cost: INR 45,000 + INR 1,800 = **INR 46,800.00**

This is a deterministic check of the current code path, **not** a complete EPF legal determination. Actual EPF coverage, qualifying wages, allocation, and ceiling treatment can depend on scheme rules and employee circumstances.

### US and Australia policies — routing-only fixtures

For each `US` and `AU` policy in both organizations, and for **all three policies in organization B**, disable all calculation toggles:

| App field | QA value |
|---|---:|
| PF enabled | No |
| ESIC enabled | No |
| PT enabled | No |
| TDS enabled | No |

The policy still needs the right country code, effective date, and active status. These zero-deduction fixtures test **which policy gets selected**, not whether the employee's taxes or contributions are correct.

### Employee salary profiles

For `US` and `AU` routing-test employees, leave PF and ESIC applicability unchecked. Do not enter any personal or real bank details; use synthetic QA values only if the form requires them. The India PF arithmetic employee must have PF applicability enabled.

## 5. Manual test cases

### A. Single-country organization: India

1. Create a fresh organization with country `IN` and currency `INR`.
2. Create one active Indian employee, an effective salary structure, and the India policy above. Approve the structure and activate the policy.
3. Create a December 2026 regular payroll run.
4. Confirm the background operation completes and the employee item is **Calculated**.
5. Check gross INR 45,000.00, employee PF INR 1,800.00, net INR 43,200.00, and country/policy trace `IN` / `QA IN ...`.
6. Submit as HR; approve as a different admin; lock as admin.
7. Confirm a payslip is created and its currency is INR. Download the PDF and check its figures and currency code.

**Pass:** The country policy is selected, calculations match the values above, and one INR payslip is generated.
**Fail:** Missing policy, wrong employee country in the calculation trace, incorrect arithmetic, or a payslip with a different currency.

### B. Single-country organization: United States

1. Create a fresh `US` / `USD` organization with one US employee and a USD salary structure.
2. Create and activate only the `US` routing-only policy.
3. Prepare the payroll for `2026-12`.
4. Confirm the calculation trace names the US policy and records country `US`; because all test deductions are disabled, net equals gross.

**Pass:** US policy is selected for the US employee and values display as USD.
**Important:** This is not a US tax calculation. The app does not currently calculate federal/state income-tax withholding or FICA correctly.

### C. Organization A: Indian company, India/US/Australia employees

1. Finish organization A setup and activate all three country policies.
2. Create a regular payroll for `2026-12`.
3. Inspect each payroll item and its calculation trace:
   - `QA-IN-001` must use `QA IN routing 2026`.
   - `QA-US-001` must use `QA US routing 2026`.
   - `QA-AU-001` must use `QA AU routing 2026`.
4. Verify the India employee's PF arithmetic. The US and Australia fixture employees have no deductions.
5. Verify the salary currency for all three is INR, as currently forced by the salary-structure form.

**Pass for current country-routing capability:** All items select policy by employee country, not just organization country.
**Known limitation:** This does not test paying the US employee USD or the Australian employee AUD.

### D. Organization B: US company, US/India/Australia employees

1. Finish organization B setup and activate its `US`, `IN`, and `AU` policies.
2. Create a regular payroll for `2026-12`.
3. Verify `QB-US-001` selects the US policy, `QB-IN-001` the India policy, and `QB-AU-001` the Australia policy.
4. Confirm the current UI creates all salary structures in USD because organization B's default currency is USD.

**Pass for current country-routing capability:** All three policies match their employees' country codes.
**Known limitation:** The Indian and Australian employees cannot be assigned INR/AUD using the current salary-structure form.

### E. Attendance and proration

Use the India test employee with basic INR 30,000 and HRA INR 15,000 in the 31-day December period.

1. Submit approved attendance with **30 present days, 1 LOP day, 0 comp-off**.
2. Recalculate the draft/exception payroll.
3. Current resolver computes payable days as `31 + comp-off − LOP = 30`. Current proration rounds each component to the nearest minor unit:
   - Basic: INR 30,000 × 30 / 31 = **INR 29,032.26**
   - HRA: INR 15,000 × 30 / 31 = **INR 14,516.13**
   - Gross: **INR 43,548.39**
   - PF: 12% × min(INR 29,032.26, INR 15,000) = **INR 1,800.00**
   - Net: **INR 41,748.39**
4. Try 31 present + 1 LOP in the import; the import should reject the row because present + LOP exceeds the period days.
5. Try duplicate employee rows in one import; the duplicate should be reported rather than silently double-counted.
6. Try an attendance record that is pending approval; payroll should create an exception until HR approves attendance.

**Note:** Current payable-days logic uses LOP and comp-off, not the entered present-days value as a direct pay multiplier. Use the values above to exercise the existing intended formula.

### F. Missing policy and effective-date behavior

1. Create an employee with country `AU`, salary structure effective for December, but no active AU policy in that organization.
2. Prepare payroll.
3. Confirm that employee is an **Exception** with a message that no active statutory policy exists for `AU`; the run must not be submitted/locked while exceptions remain.
4. Add and activate an AU policy effective **2027-01-01** only; recalculate December. It must still be an exception.
5. Activate a valid AU policy effective on or before **2026-12-01** and recalculate. The item should calculate using that policy.

### G. Background job verification

Keep the API and worker on the same environment and Redis URL. In a separate terminal, from `apps/api`, run:

```bash
bin/jobs -e development
```

Then create or recalculate a payroll from the UI.

| What to inspect | Expected |
|---|---|
| Payroll screen | Notice transitions from queued to in progress to completed, or displays a clear error |
| Background operation record | Status transitions `queued` → `running` → `completed`/`failed` |
| Run | `processing` becomes false when the operation finishes |
| Redis default queue | Job count drops after the worker takes the job |
| Worker terminal | `ProcessBackgroundOperationJob` starts and logs completion, or a useful failure |

If the UI stays queued, first verify the worker is running and both API and worker use the same `REDIS_URL` and `RAILS_ENV`. A worker connected to a different Redis database cannot see the API's queued jobs.

### H. Payroll approvals, payslip, and payment controls

For a **single-currency** test run with no exceptions:

1. HR submits the draft.
2. A different admin approves it. The same user must not submit and approve the same run.
3. Admin locks the approved run. The background operation should complete and a payslip should be generated for each calculated employee.
4. Check the payslip page and PDF for employee, period, currency, gross, deductions, and net.
5. Only use the India/INR fixture to test the current NEFT bank export. Use verified synthetic bank-profile data, never real account details.
6. Confirm payment-batch creation is refused before payroll is locked, and a duplicate batch is refused.
7. Do not run payment-batch tests on mixed-currency payroll; the batch currently has one organization currency.

## 6. Mixed-currency test: expected current limitation

Attempting to create these three salary structures through the UI under one organization is **not currently supported**:

| Employee jurisdiction | Desired salary currency |
|---|---|
| India | INR |
| United States | USD |
| Australia | AUD |

The salary form does not expose a currency choice and sends the organization's default currency for every structure. If a mixed-currency run is created by another means, payslip items may retain their structure currencies, but run-level sums and payment batches are not currency-safe.

**Do not accept or pay a mixed-currency run as correct.** A passing end-to-end multi-currency feature should include:

- Currency selection on each salary structure (or an explicit payroll-currency policy).
- Currency-aware run totals grouped by currency, or explicit FX conversion with source, rate, and effective date.
- Payment batches/export separated by currency and supported bank rails.
- UI and PDF showing each employee's actual item currency and clearly labeled run totals.
- Tests proving no raw `INR + USD + AUD` addition occurs.

## 7. Country policy research (reference, not values to blindly copy into the QA form)

### India (`IN`, `INR`)

- India has an income-tax regime with progressive slabs, rebates, surcharge/cess and individual conditions. The assessment-year label is not interchangeable with the financial-year label; verify which tax year the payroll period belongs to.
- EPF is commonly 12% employee and 12% employer for covered employees, but coverage, qualifying wages, allocation and wage ceilings matter. The test fixture above deliberately models only a simple 12% calculation capped at INR 15,000 of basic wages.
- ESI commonly uses 0.75% employee and 3.25% employer contributions for eligible employees. The commonly cited monthly wage ceiling is INR 21,000 (with a different ceiling for employees with disabilities); verify current scheme rules and coverage before using either figure.
- Professional tax is determined by the state/Union Territory, not by one national rate. Its constitutional maximum is INR 2,500 per person per year.
- Income-tax slabs and rebates are fiscal-year/assessment-year specific and differ by regime, age and personal circumstances. The Income Tax Department material for **AY 2026–27** applies to **FY 2025–26**; do not use it as the income-tax table for a December 2026 payroll (FY 2026–27). Verify the applicable AY 2027–28 rules and current withholding guidance.

### United States (`US`, `USD`)

- Federal income-tax withholding depends on tax year, W-4 information, pay frequency and withholding tables; state and local taxes depend on employee work/residence jurisdiction.
- IRS Publication 15 for 2026 lists Social Security at 6.2% employee and 6.2% employer up to a $184,500 wage base, and Medicare at 1.45% employee and 1.45% employer with no wage-base limit. Additional Medicare tax has a separate employee withholding/individual-liability rule.
- The 2026 federal income-tax brackets are marginal and vary by filing status. For a single filer, the marginal rates are 10%, 12%, 22%, 24%, 32%, 35% and 37%; the 2026 standard deduction is $16,100. These are annual individual income-tax parameters, not a flat monthly payroll deduction.
- FUTA is an employer tax; the general gross rate is 6% on the first $7,000 of wages, generally reduced by a state credit for eligible employers. State unemployment insurance and payroll tax rules also vary.
- The app's flat TDS field cannot model US federal withholding, Social Security wage caps, Medicare, state/local withholding, or employer unemployment taxes. Do not configure a US policy by relabeling these as PF/ESIC.

### Australia (`AU`, `AUD`)

- Individual income tax is progressive; residency, tax-file declaration and Medicare-levy circumstances affect withholding. State/territory payroll tax also has separate thresholds and rules.
- Published Australian resident individual marginal rates for 2026–27 are 0% up to AUD 18,200; 15% from AUD 18,201 to 45,000; 30% from AUD 45,001 to 135,000; 37% from AUD 135,001 to 190,000; and 45% above AUD 190,000. These annual brackets do not by themselves determine PAYG withholding.
- The Medicare levy is generally 2%, subject to income thresholds/reductions and family circumstances; a Medicare levy surcharge may also apply in some cases.
- The ATO's published superannuation guarantee rate is 12% from 1 July 2025, subject to eligibility and contribution-base rules. Super is an employer contribution, not an employee income-tax withholding.
- The current app has no dedicated Australian PAYG-withholding, Medicare-levy or superannuation rules. Its PF/ESIC/PT/TDS fields are not a compliant substitute.

### Official references

- [IRS Publication 15 (2026 employer tax guide)](https://www.irs.gov/publications/p15)
- [IRS 2026 federal tax adjustment, Revenue Procedure 2025-32](https://www.irs.gov/pub/irs-drop/rp-25-32.pdf)
- [IRS Social Security and Medicare taxes](https://www.irs.gov/taxtopics/tc751)
- [IRS Additional Medicare Tax](https://www.irs.gov/taxtopics/tc560)
- [IRS 2026 tax inflation adjustments](https://www.irs.gov/newsroom/irs-releases-tax-inflation-adjustments-for-tax-year-2026)
- [ATO individual income-tax rates](https://www.ato.gov.au/tax-rates-and-codes/individual-income-tax-rates)
- [ATO super guarantee percentage](https://www.ato.gov.au/businesses-and-organisations/super-for-employers/superannuation-guarantee/employer-obligations-and-entitlements/super-guarantee-percentage)
- [ATO Medicare levy](https://www.ato.gov.au/tax-rates-and-codes/medicare-levy)
- [EPFO official portal](https://www.epfindia.gov.in/)
- [ESIC official portal](https://www.esic.gov.in/)
- [Income Tax Department portal](https://www.incometax.gov.in/)

Government tax information changes and some agency pages restrict automated access. Verify current official guidance and the relevant state/territory before treating any rate as operational.

## 8. Manual result log

Copy this table for each run:

| Scenario | Organization country/currency | Period | Employee country(s) | Active policies | Worker result | Payroll result | Currency result | Pass/fail and notes |
|---|---|---|---|---|---|---|---|---|
| India single-country |  |  |  |  |  |  |  |  |
| US single-country |  |  |  |  |  |  |  |  |
| India organization / mixed employee countries |  |  |  |  |  |  |  |  |
| US organization / mixed employee countries |  |  |  |  |  |  |  |  |
| Missing policy |  |  |  |  |  |  |  |  |
| Attendance proration |  |  |  |  |  |  |  |  |
| Mixed currencies (known gap) |  |  |  |  |  |  |  |  |
