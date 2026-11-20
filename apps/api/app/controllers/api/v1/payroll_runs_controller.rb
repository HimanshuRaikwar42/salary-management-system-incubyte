module Api
  module V1
    class PayrollRunsController < ApplicationController
      def index
        runs = PayrollRun.where(organization_id: params[:organization_id]).order(created_at: :desc)
        render json: runs.map { |run| payroll_run_json(run) }
      end

      def show
        run = PayrollRun.includes(payroll_items: :employee).find(params[:id])
        render json: payroll_run_json(run).merge(
          items: run.payroll_items.map { |item| { id: item.id, employee: item.employee.email, status: item.status, gross_minor: item.gross_minor, deductions_minor: item.deductions_minor, net_minor: item.net_minor } }
        )
      end

      def create
        run = PayrollRun.create!(organization_id: params[:organization_id], period: params[:period], run_type: params.fetch(:run_type, "regular"))
        PayrollPreparationService.call(run)
        run.recalculate_totals!
        render json: payroll_run_json(run), status: :created
      end

      private

      def payroll_run_json(run)
        { id: run.id, organization_id: run.organization_id, period: run.period, run_type: run.run_type, status: run.status, headcount: run.headcount, gross_minor: run.gross_minor, deductions_minor: run.deductions_minor, employer_cost_minor: run.employer_cost_minor, net_minor: run.net_minor }
      end
    end
  end
end
