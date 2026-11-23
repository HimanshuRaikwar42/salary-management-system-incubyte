module Api
  module V1
    class PayslipsController < ApplicationController
      before_action :authenticate_api_user!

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
        render json: payslip_json(find_payslip).merge(calculation_trace: parse_trace(find_payslip.payroll_item.calculation_trace))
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
        {
          id: payslip.id,
          employee_id: payslip.employee_id,
          employee_name: payslip.employee.name,
          employee_number: payslip.employee.employee_number,
          period: payslip.period,
          gross_minor: payslip.gross_minor,
          deductions_minor: payslip.deductions_minor,
          net_minor: payslip.net_minor,
          currency: payslip.currency,
          checksum: payslip.checksum,
          generated_at: payslip.generated_at
        }
      end

      def parse_trace(raw)
        JSON.parse(raw || "{}")
      rescue JSON::ParserError
        {}
      end
    end
  end
end
