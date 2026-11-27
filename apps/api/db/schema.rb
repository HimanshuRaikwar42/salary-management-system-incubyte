# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_11_25_163000) do
  create_table "attendance_imports", force: :cascade do |t|
    t.integer "organization_id", null: false
    t.string "period", null: false
    t.string "source", default: "manual", null: false
    t.integer "status", default: 0, null: false
    t.integer "record_count", default: 0, null: false
    t.integer "error_count", default: 0, null: false
    t.text "notes"
    t.integer "created_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["organization_id", "period"], name: "index_attendance_imports_on_organization_id_and_period"
    t.index ["organization_id"], name: "index_attendance_imports_on_organization_id"
  end

  create_table "attendance_records", force: :cascade do |t|
    t.integer "organization_id", null: false
    t.integer "employee_id", null: false
    t.integer "attendance_import_id"
    t.string "period", null: false
    t.decimal "present_days", precision: 8, scale: 2, default: "0.0", null: false
    t.decimal "lop_days", precision: 8, scale: 2, default: "0.0", null: false
    t.decimal "compoff_days", precision: 8, scale: 2, default: "0.0", null: false
    t.string "source", default: "manual", null: false
    t.string "external_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "status", default: 1, null: false
    t.integer "submitted_by_id"
    t.integer "reviewed_by_id"
    t.datetime "reviewed_at"
    t.text "review_notes"
    t.index ["attendance_import_id"], name: "index_attendance_records_on_attendance_import_id"
    t.index ["employee_id", "period"], name: "index_attendance_records_on_employee_id_and_period", unique: true
    t.index ["employee_id"], name: "index_attendance_records_on_employee_id"
    t.index ["organization_id", "period", "status"], name: "index_attendance_records_for_review"
    t.index ["organization_id"], name: "index_attendance_records_on_organization_id"
  end

  create_table "audit_events", force: :cascade do |t|
    t.integer "organization_id"
    t.integer "actor_id"
    t.string "action", null: false
    t.string "subject_type"
    t.integer "subject_id"
    t.text "metadata"
    t.string "ip_address"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["action"], name: "index_audit_events_on_action"
    t.index ["actor_id"], name: "index_audit_events_on_actor_id"
    t.index ["organization_id", "created_at"], name: "index_audit_events_on_organization_id_and_created_at"
    t.index ["organization_id"], name: "index_audit_events_on_organization_id"
    t.index ["subject_type", "subject_id"], name: "index_audit_events_on_subject_type_and_subject_id"
  end

  create_table "background_operations", force: :cascade do |t|
    t.integer "organization_id", null: false
    t.integer "actor_id"
    t.string "operation_type", null: false
    t.integer "status", default: 0, null: false
    t.string "resource_type"
    t.bigint "resource_id"
    t.text "payload"
    t.text "error_message"
    t.datetime "started_at"
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["actor_id"], name: "index_background_operations_on_actor_id"
    t.index ["organization_id", "created_at"], name: "index_background_operations_on_organization_id_and_created_at"
    t.index ["organization_id", "resource_type", "resource_id", "operation_type"], name: "idx_unique_active_background_operations", unique: true, where: "status IN (0, 1)"
    t.index ["organization_id"], name: "index_background_operations_on_organization_id"
    t.index ["resource_type", "resource_id"], name: "index_background_operations_on_resource_type_and_resource_id"
  end

  create_table "employees", force: :cascade do |t|
    t.integer "organization_id", null: false
    t.string "employee_number"
    t.string "first_name"
    t.string "last_name"
    t.string "email"
    t.integer "employment_status", default: 0, null: false
    t.date "joining_date"
    t.date "confirmation_date"
    t.date "separation_date"
    t.integer "manager_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "country_code"
    t.string "phone"
    t.date "date_of_birth"
    t.string "gender"
    t.string "department"
    t.string "designation"
    t.string "employment_type"
    t.string "work_location"
    t.string "address_line1"
    t.string "address_line2"
    t.string "city"
    t.string "state"
    t.string "postal_code"
    t.index ["manager_id"], name: "index_employees_on_manager_id"
    t.index ["organization_id", "employee_number"], name: "index_employees_on_organization_id_and_employee_number", unique: true
    t.index ["organization_id"], name: "index_employees_on_organization_id"
  end

  create_table "jwt_denylists", force: :cascade do |t|
    t.string "jti", null: false
    t.datetime "exp", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["jti"], name: "index_jwt_denylists_on_jti", unique: true
  end

  create_table "organizations", force: :cascade do |t|
    t.string "name", null: false
    t.string "legal_name"
    t.string "country_code"
    t.string "default_currency"
    t.string "timezone"
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "address_line1"
    t.string "address_line2"
    t.string "city"
    t.string "state"
    t.string "postal_code"
    t.string "phone"
    t.string "email"
    t.string "website"
    t.index ["name"], name: "index_organizations_on_name", unique: true
  end

  create_table "payment_batch_items", force: :cascade do |t|
    t.integer "payment_batch_id", null: false
    t.integer "payroll_item_id", null: false
    t.integer "employee_id", null: false
    t.integer "amount_minor", limit: 8, default: 0, null: false
    t.string "account_name"
    t.string "account_number_masked"
    t.string "account_number"
    t.string "ifsc"
    t.integer "status", default: 0, null: false
    t.string "failure_reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["employee_id"], name: "index_payment_batch_items_on_employee_id"
    t.index ["payment_batch_id"], name: "index_payment_batch_items_on_payment_batch_id"
    t.index ["payroll_item_id"], name: "index_payment_batch_items_on_payroll_item_id"
  end

  create_table "payment_batches", force: :cascade do |t|
    t.integer "organization_id", null: false
    t.integer "payroll_run_id", null: false
    t.integer "status", default: 0, null: false
    t.string "bank_format", default: "neft_csv", null: false
    t.integer "item_count", default: 0, null: false
    t.integer "payable_count", default: 0, null: false
    t.integer "total_minor", limit: 8, default: 0, null: false
    t.string "currency", default: "USD", null: false
    t.text "export_csv"
    t.datetime "exported_at"
    t.integer "created_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "paid_at"
    t.integer "paid_by_id"
    t.string "payment_reference"
    t.index ["created_by_id"], name: "index_payment_batches_on_created_by_id"
    t.index ["organization_id"], name: "index_payment_batches_on_organization_id"
    t.index ["paid_by_id"], name: "index_payment_batches_on_paid_by_id"
    t.index ["payroll_run_id"], name: "index_payment_batches_on_payroll_run_id", unique: true
  end

  create_table "payroll_items", force: :cascade do |t|
    t.integer "payroll_run_id", null: false
    t.integer "employee_id", null: false
    t.integer "salary_structure_id"
    t.integer "status", default: 0, null: false
    t.integer "period_days", default: 0, null: false
    t.decimal "payable_days", precision: 8, scale: 2, default: "0.0", null: false
    t.decimal "lop_days", precision: 8, scale: 2, default: "0.0", null: false
    t.decimal "compoff_days", precision: 8, scale: 2, default: "0.0", null: false
    t.integer "gross_minor", limit: 8, default: 0, null: false
    t.integer "deductions_minor", limit: 8, default: 0, null: false
    t.integer "employer_cost_minor", limit: 8, default: 0, null: false
    t.integer "net_minor", limit: 8, default: 0, null: false
    t.string "currency", default: "USD", null: false
    t.text "calculation_trace"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["employee_id"], name: "index_payroll_items_on_employee_id"
    t.index ["payroll_run_id", "employee_id"], name: "index_payroll_items_on_payroll_run_id_and_employee_id", unique: true
    t.index ["payroll_run_id"], name: "index_payroll_items_on_payroll_run_id"
    t.index ["salary_structure_id"], name: "index_payroll_items_on_salary_structure_id"
  end

  create_table "payroll_runs", force: :cascade do |t|
    t.integer "organization_id", null: false
    t.string "period", null: false
    t.integer "run_type", default: 0, null: false
    t.integer "status", default: 0, null: false
    t.integer "headcount", default: 0, null: false
    t.integer "gross_minor", limit: 8, default: 0, null: false
    t.integer "deductions_minor", limit: 8, default: 0, null: false
    t.integer "employer_cost_minor", limit: 8, default: 0, null: false
    t.integer "net_minor", limit: 8, default: 0, null: false
    t.integer "created_by_id"
    t.integer "approved_by_id"
    t.datetime "locked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "submitted_at"
    t.integer "submitted_by_id"
    t.boolean "processing", default: false, null: false
    t.index ["approved_by_id"], name: "index_payroll_runs_on_approved_by_id"
    t.index ["created_by_id"], name: "index_payroll_runs_on_created_by_id"
    t.index ["organization_id", "period", "run_type"], name: "index_payroll_runs_on_organization_id_and_period_and_run_type", unique: true
    t.index ["organization_id"], name: "index_payroll_runs_on_organization_id"
    t.index ["submitted_by_id"], name: "index_payroll_runs_on_submitted_by_id"
  end

  create_table "payslips", force: :cascade do |t|
    t.integer "organization_id", null: false
    t.integer "payroll_item_id", null: false
    t.integer "employee_id", null: false
    t.string "period", null: false
    t.integer "gross_minor", limit: 8, default: 0, null: false
    t.integer "deductions_minor", limit: 8, default: 0, null: false
    t.integer "net_minor", limit: 8, default: 0, null: false
    t.string "currency", default: "USD", null: false
    t.string "checksum"
    t.binary "pdf_data"
    t.datetime "generated_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "employee_snapshot"
    t.text "organization_snapshot"
    t.integer "pdf_renderer_version", default: 0, null: false
    t.index ["employee_id"], name: "index_payslips_on_employee_id"
    t.index ["organization_id", "period"], name: "index_payslips_on_organization_id_and_period"
    t.index ["organization_id"], name: "index_payslips_on_organization_id"
    t.index ["payroll_item_id"], name: "index_payslips_on_payroll_item_id", unique: true
  end

  create_table "salary_profiles", force: :cascade do |t|
    t.integer "employee_id", null: false
    t.integer "status", default: 0, null: false
    t.boolean "pf_applicable"
    t.string "pf_number"
    t.boolean "esic_applicable"
    t.string "esic_number"
    t.boolean "salary_account"
    t.string "account_name"
    t.string "encrypted_account_number"
    t.string "ifsc"
    t.string "account_phone"
    t.datetime "verified_at"
    t.integer "verified_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "bank_name"
    t.string "branch_name"
    t.index ["employee_id"], name: "index_salary_profiles_on_employee_id", unique: true
    t.index ["verified_by_id"], name: "index_salary_profiles_on_verified_by_id"
  end

  create_table "salary_structures", force: :cascade do |t|
    t.integer "employee_id", null: false
    t.integer "organization_id", null: false
    t.integer "status", default: 0, null: false
    t.date "effective_from"
    t.date "effective_to"
    t.date "appraisal_date"
    t.date "next_appraisal_date"
    t.integer "notice_period"
    t.boolean "service_agreement"
    t.integer "ctc_minor", limit: 8
    t.string "currency"
    t.integer "basic_minor", limit: 8
    t.integer "hra_minor", limit: 8
    t.text "appraisal_note"
    t.datetime "approved_at"
    t.integer "approved_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["approved_by_id"], name: "index_salary_structures_on_approved_by_id"
    t.index ["employee_id", "effective_from"], name: "index_salary_structures_on_employee_id_and_effective_from"
    t.index ["employee_id"], name: "index_salary_structures_on_employee_id"
    t.index ["organization_id"], name: "index_salary_structures_on_organization_id"
  end

  create_table "statutory_policies", force: :cascade do |t|
    t.integer "organization_id", null: false
    t.string "name", null: false
    t.string "country_code", null: false
    t.date "effective_from", null: false
    t.date "effective_to"
    t.integer "status", default: 0, null: false
    t.boolean "pf_enabled", default: true, null: false
    t.decimal "pf_employee_rate", precision: 8, scale: 4, default: "12.0", null: false
    t.decimal "pf_employer_rate", precision: 8, scale: 4, default: "12.0", null: false
    t.integer "pf_wage_ceiling_minor", limit: 8, default: 1500000, null: false
    t.boolean "esic_enabled", default: false, null: false
    t.decimal "esic_employee_rate", precision: 8, scale: 4, default: "0.75", null: false
    t.decimal "esic_employer_rate", precision: 8, scale: 4, default: "3.25", null: false
    t.integer "esic_wage_ceiling_minor", limit: 8, default: 2100000, null: false
    t.boolean "pt_enabled", default: false, null: false
    t.integer "pt_amount_minor", limit: 8, default: 0, null: false
    t.integer "pt_threshold_minor", limit: 8, default: 0, null: false
    t.boolean "tds_enabled", default: false, null: false
    t.decimal "tds_rate", precision: 8, scale: 4, default: "0.0", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["organization_id", "country_code", "status", "effective_from"], name: "index_statutory_policies_on_org_country_status_date"
    t.index ["organization_id", "effective_from"], name: "index_statutory_policies_on_organization_id_and_effective_from"
    t.index ["organization_id"], name: "index_statutory_policies_on_organization_id"
  end

  create_table "users", force: :cascade do |t|
    t.integer "organization_id"
    t.integer "employee_id"
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.integer "role", default: 0, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.string "jti", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["employee_id"], name: "index_users_on_employee_id"
    t.index ["organization_id"], name: "index_users_on_organization_id"
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "attendance_imports", "organizations"
  add_foreign_key "attendance_records", "attendance_imports"
  add_foreign_key "attendance_records", "employees"
  add_foreign_key "attendance_records", "organizations"
  add_foreign_key "audit_events", "organizations"
  add_foreign_key "audit_events", "users", column: "actor_id"
  add_foreign_key "background_operations", "organizations"
  add_foreign_key "background_operations", "users", column: "actor_id"
  add_foreign_key "employees", "employees", column: "manager_id"
  add_foreign_key "employees", "organizations"
  add_foreign_key "payment_batch_items", "employees"
  add_foreign_key "payment_batch_items", "payment_batches"
  add_foreign_key "payment_batch_items", "payroll_items"
  add_foreign_key "payment_batches", "organizations"
  add_foreign_key "payment_batches", "payroll_runs"
  add_foreign_key "payroll_items", "employees"
  add_foreign_key "payroll_items", "payroll_runs"
  add_foreign_key "payroll_items", "salary_structures"
  add_foreign_key "payroll_runs", "employees", column: "approved_by_id"
  add_foreign_key "payroll_runs", "employees", column: "created_by_id"
  add_foreign_key "payroll_runs", "organizations"
  add_foreign_key "payslips", "employees"
  add_foreign_key "payslips", "organizations"
  add_foreign_key "payslips", "payroll_items"
  add_foreign_key "salary_profiles", "employees"
  add_foreign_key "salary_profiles", "employees", column: "verified_by_id"
  add_foreign_key "salary_structures", "employees"
  add_foreign_key "salary_structures", "employees", column: "approved_by_id"
  add_foreign_key "salary_structures", "organizations"
  add_foreign_key "statutory_policies", "organizations"
  add_foreign_key "users", "employees"
  add_foreign_key "users", "organizations"
end
