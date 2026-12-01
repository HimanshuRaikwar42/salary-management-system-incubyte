module Api
  module V1
    class PayslipsController < ApplicationController
      before_action :authenticate_api_user!
      before_action :require_hr!

      def index
        scope = Payslip.includes(:employee, :payroll_item).where(organization_id: organization_scope_id).order(created_at: :desc)
        scope = scope.where(period: params[:period]) if params[:period].present?
        page = Integer(params.fetch(:page, "1").to_s, 10)
        per_page = Integer(params.fetch(:per_page, "25").to_s, 10)
        return render json: { error: { code: "invalid_pagination", message: "Page must be positive and per_page must be between 1 and 100" } }, status: :bad_request if page < 1 || per_page < 1 || per_page > 100

        records = scope.offset((page - 1) * per_page).limit(per_page)
        total = scope.count
        render json: {
          data: records.map { |payslip| payslip_json(payslip) },
          meta: { page: page, per_page: per_page, total: total, total_pages: (total.to_f / per_page).ceil }
        }
      rescue ArgumentError
        render json: { error: { code: "invalid_pagination", message: "Page and per_page must be integers" } }, status: :bad_request
      end

      def show
        payslip = find_payslip
        item = payslip.payroll_item
        render json: payslip_json(payslip).merge(
          organization: parse_snapshot(payslip.organization_snapshot, PayslipGenerationService.organization_snapshot(payslip.organization)),
          employee: parse_snapshot(payslip.employee_snapshot, PayslipGenerationService.employee_snapshot(payslip.employee)),
          payroll_run: {
            id: item.payroll_run_id,
            period: item.payroll_run.period,
            run_type: item.payroll_run.run_type,
            status: item.payroll_run.status,
            period_days: item.period_days,
            payable_days: item.payable_days,
            lop_days: item.lop_days,
            compoff_days: item.compoff_days,
            employer_cost_minor: item.employer_cost_minor
          },
          calculation_trace: parse_trace(item.calculation_trace)
        )
      end

      def pdf
        payslip = find_payslip.ensure_pdf!
        AuditLogger.record(action: "payslip.downloaded", actor: current_user, organization: payslip.organization, subject: payslip, ip_address: request.remote_ip)
        send_data payslip.pdf_data,
                  filename: "payslip-#{payslip.employee.employee_number}-#{payslip.period}.pdf",
                  type: "application/pdf",
                  disposition: "attachment"
      end

      private

      def find_payslip
        @find_payslip ||= begin
          scope = Payslip.includes(:employee, :payroll_item, :organization)
          scope = scope.where(organization_id: current_user.organization_id) unless current_user.super_admin?
          scope.find(params[:id])
        end
      end

      def payslip_json(payslip)
        employee_snapshot = parse_snapshot(payslip.employee_snapshot, PayslipGenerationService.employee_snapshot(payslip.employee))
        {
          id: payslip.id,
          employee_id: payslip.employee_id,
          organization_id: payslip.organization_id,
          employee_name: [ employee_snapshot["first_name"], employee_snapshot["last_name"] ].compact_blank.join(" "),
          employee_number: employee_snapshot["employee_number"],
          period: payslip.period,
          gross_minor: payslip.gross_minor,
          deductions_minor: payslip.deductions_minor,
          net_minor: payslip.net_minor,
          currency: payslip.currency,
          checksum: payslip.checksum,
          generated_at: payslip.generated_at
        }
      end

      def parse_snapshot(raw, fallback)
        return fallback if raw.blank?

        JSON.parse(raw)
      rescue JSON::ParserError
        fallback
      end

      def parse_trace(raw)
        JSON.parse(raw || "{}")
      rescue JSON::ParserError
        {}
      end
    end
  end
end
