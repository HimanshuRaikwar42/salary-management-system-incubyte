module Api
  module V1
    class EmployeesController < ApplicationController
      before_action :authenticate_api_user!
      before_action :require_hr!
      before_action :require_admin!, only: [ :verify_payroll_profile ]

      def index
        organization_id = current_user.super_admin? ? params[:organization_id] : current_user.organization_id
        scope = Employee.includes(:organization).where(organization_id: organization_id)
        scope = scope.where("first_name LIKE ? OR last_name LIKE ? OR employee_number LIKE ?", "%#{params[:search]}%", "%#{params[:search]}%", "%#{params[:search]}%") if params[:search].present?
        scope = scope.where(employment_status: :active) if params[:employment_status] == "active"

        page = Integer(params.fetch(:page, "1"), 10)
        per_page = Integer(params.fetch(:per_page, "25"), 10)
        return render json: { error: { code: "invalid_pagination", message: "Page must be positive and per_page must be between 1 and 100" } }, status: :bad_request if page < 1 || per_page < 1 || per_page > 100

        employees = scope.order(:employee_number).offset((page - 1) * per_page).limit(per_page)
        total = scope.count
        render json: {
          data: employees.map { |employee| employee_json(employee) },
          meta: { page: page, per_page: per_page, total: total, total_pages: (total.to_f / per_page).ceil }
        }
      rescue ArgumentError
        render json: { error: { code: "invalid_pagination", message: "Page and per_page must be integers" } }, status: :bad_request
      end

      def show
        employee = scoped_employees.includes(
          :organization, :manager, :user, :salary_profile, :salary_structures,
          :payslips, :attendance_records, payroll_items: [ :payroll_run, :payslip ]
        ).find(params[:id])
        render json: employee_json(employee).merge(
          organization: organization_json(employee.organization),
          manager: employee.manager && { id: employee.manager.id, name: employee.manager.name, employee_number: employee.manager.employee_number },
          user_account: employee.user && { id: employee.user.id, email: employee.user.email, role: employee.user.role, active: employee.user.active },
          salary_profile: salary_profile_json(employee.salary_profile),
          salary_structures: employee.salary_structures.order(effective_from: :desc).limit(50).map { |structure| salary_structure_json(structure) },
          payroll_history: employee.payroll_items.includes(:payroll_run, :payslip).joins(:payroll_run).order("payroll_runs.period DESC").limit(24).map { |item| payroll_item_json(item) },
          payslips: employee.payslips.order(period: :desc).limit(24).map { |payslip| payslip_json(payslip) },
          attendance_history: employee.attendance_records.order(period: :desc).limit(24).map { |record| attendance_json(record) }
        )
      end

      def create
        employee = Employee.transaction do
          record = scoped_organization.employees.create!(employee_params)
          save_salary_profile(record)
          record
        end
        AuditLogger.record(action: "employee.created", actor: current_user, organization: employee.organization, subject: employee)
        render json: employee_json(employee.reload), status: :created
      end

      def update
        employee = scoped_employees.find(params[:id])
        Employee.transaction do
          employee.update!(employee_params)
          save_salary_profile(employee)
        end
        AuditLogger.record(action: "employee.updated", actor: current_user, organization: employee.organization, subject: employee)
        render json: employee_json(employee.reload)
      end

      def destroy
        employee = scoped_employees.find(params[:id])
        raise DomainError, "Employee already separated" if employee.separated?

        employee.update!(employment_status: :separated, separation_date: Date.current)
        AuditLogger.record(action: "employee.separated", actor: current_user, organization: employee.organization, subject: employee)
        render json: employee_json(employee)
      end

      def verify_payroll_profile
        employee = scoped_employees.find(params[:id])
        profile = employee.salary_profile || raise(DomainError, "Create a payroll profile before verifying it")
        raise DomainError, "Add a salary account, account holder, account number and routing code before verification" unless profile.salary_account? && profile.account_name.present? && profile.encrypted_account_number.present? && profile.ifsc.present?

        profile.update!(status: :verified, verified_at: Time.current)
        AuditLogger.record(action: "employee.payroll_profile_verified", actor: current_user, organization: employee.organization, subject: employee)
        render json: salary_profile_json(profile)
      end

      private

      def employee_json(employee)
        {
          id: employee.id,
          organization_id: employee.organization_id,
          employee_number: employee.employee_number,
          first_name: employee.first_name,
          last_name: employee.last_name,
          name: employee.name,
          email: employee.email,
          employment_status: employee.employment_status,
          joining_date: employee.joining_date,
          confirmation_date: employee.confirmation_date,
          separation_date: employee.separation_date,
          manager_id: employee.manager_id,
          country_code: employee.country_code,
          phone: employee.phone,
          date_of_birth: employee.date_of_birth,
          gender: employee.gender,
          department: employee.department,
          designation: employee.designation,
          employment_type: employee.employment_type,
          work_location: employee.work_location,
          address_line1: employee.address_line1,
          address_line2: employee.address_line2,
          city: employee.city,
          state: employee.state,
          postal_code: employee.postal_code
        }
      end

      def scoped_employees
        scope = Employee.all
        scope = scope.where(organization_id: current_user.organization_id) unless current_user.super_admin?
        scope
      end

      def scoped_organization
        organization = if current_user.super_admin?
          Organization.active.find(params.require(:organization_id))
        else
          Organization.active.find(current_user.organization_id)
        end
        organization
      end

      def employee_params
        permitted = params.permit(
          :employee_number, :first_name, :last_name, :email, :employment_status,
          :joining_date, :confirmation_date, :separation_date, :manager_id,
          :country_code, :phone, :date_of_birth, :gender, :department, :designation,
          :employment_type, :work_location, :address_line1, :address_line2, :city,
          :state, :postal_code
        )
        permitted[:manager_id] = scoped_employees.find(permitted[:manager_id]).id if permitted[:manager_id].present?
        permitted
      end

      def save_salary_profile(employee)
        return unless params[:salary_profile].present?

        attrs = params.require(:salary_profile).permit(
          :pf_applicable, :pf_number, :esic_applicable, :esic_number,
          :salary_account, :account_name, :encrypted_account_number, :ifsc,
          :account_phone, :bank_name, :branch_name
        )
        profile = employee.salary_profile || employee.build_salary_profile
        bank_fields = %w[salary_account account_name encrypted_account_number ifsc bank_name branch_name]
        bank_details_changed = bank_fields.any? { |field| attrs.key?(field) && profile.public_send(field) != attrs[field] }
        profile.assign_attributes(attrs)
        if bank_details_changed
          profile.status = :onboarding
          profile.verified_at = nil
        end
        profile.save!
      end

      def salary_profile_json(profile)
        return nil unless profile

        {
          status: profile.status,
          pf_applicable: profile.pf_applicable,
          pf_number: profile.pf_number,
          esic_applicable: profile.esic_applicable,
          esic_number: profile.esic_number,
          salary_account: profile.salary_account,
          account_name: profile.account_name,
          account_number_masked: mask_account_number(profile.encrypted_account_number),
          ifsc: profile.ifsc,
          account_phone: profile.account_phone,
          bank_name: profile.bank_name,
          branch_name: profile.branch_name,
          verified_at: profile.verified_at
        }
      end

      def mask_account_number(value)
        return nil if value.blank?

        "#{'*' * [ value.length - 4, 0 ].max}#{value.last(4)}"
      end

      def salary_structure_json(structure)
        {
          id: structure.id,
          status: structure.status,
          effective_from: structure.effective_from,
          effective_to: structure.effective_to,
          ctc_minor: structure.ctc_minor,
          basic_minor: structure.basic_minor,
          hra_minor: structure.hra_minor,
          currency: structure.currency,
          appraisal_date: structure.appraisal_date,
          next_appraisal_date: structure.next_appraisal_date,
          notice_period: structure.notice_period,
          service_agreement: structure.service_agreement,
          appraisal_note: structure.appraisal_note
        }
      end

      def payroll_item_json(item)
        {
          id: item.id,
          period: item.payroll_run.period,
          run_type: item.payroll_run.run_type,
          run_status: item.payroll_run.status,
          item_status: item.status,
          gross_minor: item.gross_minor,
          deductions_minor: item.deductions_minor,
          net_minor: item.net_minor,
          currency: item.currency,
          payslip_id: item.payslip&.id,
          calculation: parse_json(item.calculation_trace)
        }
      end

      def payslip_json(payslip)
        {
          id: payslip.id,
          period: payslip.period,
          gross_minor: payslip.gross_minor,
          deductions_minor: payslip.deductions_minor,
          net_minor: payslip.net_minor,
          currency: payslip.currency,
          generated_at: payslip.generated_at
        }
      end

      def attendance_json(record)
        {
          id: record.id,
          period: record.period,
          present_days: record.present_days,
          lop_days: record.lop_days,
          compoff_days: record.compoff_days,
          source: record.source
        }
      end

      def organization_json(organization)
        {
          id: organization.id,
          name: organization.name,
          legal_name: organization.legal_name,
          country_code: organization.country_code,
          default_currency: organization.default_currency,
          address_line1: organization.address_line1,
          address_line2: organization.address_line2,
          city: organization.city,
          state: organization.state,
          postal_code: organization.postal_code,
          phone: organization.phone,
          email: organization.email,
          website: organization.website
        }
      end

      def parse_json(value)
        JSON.parse(value || "{}")
      rescue JSON::ParserError
        {}
      end
    end
  end
end
