export type SessionUser = {
  id: number
  email: string
  role: string
  organization_id: number | null
  employee_id?: number | null
  employee_name?: string | null
  employee_number?: string | null
  employee_country_code?: string | null
}
export type Organization = {
  id: number
  name: string
  legal_name?: string | null
  country_code: string
  default_currency: string
  timezone?: string | null
  status?: string
  address_line1?: string | null
  address_line2?: string | null
  city?: string | null
  state?: string | null
  postal_code?: string | null
  phone?: string | null
  email?: string | null
  website?: string | null
}
export type ManagedUser = {
  id: number
  organization_id: number | null
  organization_name: string | null
  email: string
  role: 'hr' | 'admin' | 'super_admin' | 'employee'
  employee_id?: number | null
  employee_name?: string | null
  employee_number?: string | null
  active: boolean
  created_at: string
}
export type Employee = {
  id: number
  organization_id: number
  employee_number: string
  first_name: string
  last_name: string
  name: string
  email: string
  employment_status: string
  joining_date: string | null
  confirmation_date?: string | null
  separation_date?: string | null
  manager_id?: number | null
  country_code: string
  phone?: string | null
  date_of_birth?: string | null
  gender?: string | null
  department?: string | null
  designation?: string | null
  employment_type?: string | null
  work_location?: string | null
  address_line1?: string | null
  address_line2?: string | null
  city?: string | null
  state?: string | null
  postal_code?: string | null
}
export type PageMeta = { page: number; per_page: number; total: number; total_pages: number }
export type Paginated<T> = { data: T[]; meta: PageMeta }
export type PayrollRun = {
  id: number
  organization_id: number
  period: string
  run_type: string
  status: string
  processing?: boolean
  headcount: number
  exception_count: number
  gross_minor: number
  deductions_minor: number
  employer_cost_minor: number
  net_minor: number
  submitted_at?: string | null
  locked_at?: string | null
  actions: { recalculate: boolean; submit: boolean; approve: boolean; lock: boolean; create_payment_batch: boolean }
}
export type BackgroundOperation = {
  id: number
  organization_id: number
  operation_type: string
  status: 'queued' | 'running' | 'completed' | 'failed'
  resource_type: string | null
  resource_id: number | null
  error_message: string | null
  created_at: string
  started_at: string | null
  completed_at: string | null
}
export type PayrollItem = {
  id: number
  employee_id: number
  employee: string
  employee_number: string
  status: string
  payable_days: number
  lop_days: number
  compoff_days: number
  gross_minor: number
  deductions_minor: number
  net_minor: number
  currency: string
  employer_cost_minor: number
  period_days: number
  calculation: Record<string, number | string | null>
}
export type PayrollItemPage = { items: PayrollItem[]; item_count: number; meta: PageMeta; organization: Organization }
export type SalaryStructure = {
  id: number
  employee_id: number
  employee_name: string
  employee_number: string
  status: string
  effective_from: string
  effective_to: string | null
  appraisal_date: string | null
  next_appraisal_date: string | null
  notice_period: number | null
  service_agreement: boolean | null
  ctc_minor: number
  currency: string
  basic_minor: number
  hra_minor: number
  appraisal_note: string | null
}
export type Payslip = {
  id: number
  employee_name: string
  employee_number: string
  period: string
  gross_minor: number
  deductions_minor: number
  net_minor: number
  currency: string
  checksum: string | null
  organization_id?: number
  employee_id?: number
  generated_at?: string | null
}
export type PayslipDetail = Payslip & {
  organization: Organization
  employee: Employee & { salary_profile?: Record<string, string | null> }
  payroll_run: {
    id: number
    period: string
    run_type: string
    status: string
    period_days: number
    payable_days: number
    lop_days: number
    compoff_days: number
    employer_cost_minor: number
  }
  calculation_trace: Record<string, number | string | null>
}
export type PaymentBatch = {
  id: number
  payroll_run_id: number
  period: string
  status: string
  bank_format: string
  item_count: number
  payable_count: number
  missing_bank_count?: number
  total_minor: number
  currency: string
  meta?: PageMeta
  items?: Array<{
    id: number
    employee_id: number
    employee_name: string
    employee_number: string
    amount_minor: number
    account_number_masked: string | null
    ifsc: string | null
    status: string
    failure_reason: string | null
  }>
}
export type StatutoryPolicy = {
  id: number
  name: string
  country_code: string
  effective_from: string
  effective_to: string | null
  status: string
  pf_enabled: boolean
  pf_employee_rate: string
  pf_employer_rate: string
  pf_wage_ceiling_minor: number
  esic_enabled: boolean
  esic_employee_rate: string
  esic_employer_rate: string
  esic_wage_ceiling_minor: number
  pt_enabled: boolean
  pt_amount_minor: number
  pt_threshold_minor: number
  tds_enabled: boolean
  tds_rate: string
  notes: string | null
}
export type AuditEvent = {
  id: number
  action: string
  actor_email: string | null
  subject_type: string | null
  subject_id: number | null
  metadata: Record<string, unknown> | null
  created_at: string
}
export type AttendanceImport = {
  id: number
  period: string
  source: string
  status: string
  record_count: number
  error_count: number
  notes: string | null
  created_at: string
}
export type AttendanceRecord = {
  id: number
  employee_id: number
  employee_name: string
  employee_number: string
  employee_country_code: string
  period: string
  present_days: number
  lop_days: number
  compoff_days: number
  source: string
  status: 'pending' | 'approved' | 'rejected'
  submitted_by: string | null
  reviewed_by: string | null
  reviewed_at: string | null
  review_notes: string | null
}
