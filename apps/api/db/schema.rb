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

ActiveRecord::Schema[8.1].define(version: 2026_11_20_111000) do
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
    t.index ["name"], name: "index_organizations_on_name", unique: true
  end

  create_table "payroll_items", force: :cascade do |t|
    t.integer "payroll_run_id", null: false
    t.integer "employee_id", null: false
    t.integer "salary_structure_id"
    t.integer "status", default: 0, null: false
    t.integer "period_days", default: 0, null: false
    t.integer "payable_days", default: 0, null: false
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
    t.index ["approved_by_id"], name: "index_payroll_runs_on_approved_by_id"
    t.index ["created_by_id"], name: "index_payroll_runs_on_created_by_id"
    t.index ["organization_id", "period", "run_type"], name: "index_payroll_runs_on_organization_id_and_period_and_run_type", unique: true
    t.index ["organization_id"], name: "index_payroll_runs_on_organization_id"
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

  add_foreign_key "employees", "employees", column: "manager_id"
  add_foreign_key "employees", "organizations"
  add_foreign_key "payroll_items", "employees"
  add_foreign_key "payroll_items", "payroll_runs"
  add_foreign_key "payroll_items", "salary_structures"
  add_foreign_key "payroll_runs", "employees", column: "approved_by_id"
  add_foreign_key "payroll_runs", "employees", column: "created_by_id"
  add_foreign_key "payroll_runs", "organizations"
  add_foreign_key "salary_profiles", "employees"
  add_foreign_key "salary_profiles", "employees", column: "verified_by_id"
  add_foreign_key "salary_structures", "employees"
  add_foreign_key "salary_structures", "employees", column: "approved_by_id"
  add_foreign_key "salary_structures", "organizations"
  add_foreign_key "users", "employees"
  add_foreign_key "users", "organizations"
end
