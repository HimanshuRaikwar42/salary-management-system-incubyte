module Api
  module V1
    class PayrollRunsController < ApplicationController
      before_action :authenticate_api_user!, only: [:index, :show, :create, :submit, :approve, :lock]

      def index
        organization_id = current_user.super_admin? ? params[:organization_id] : current_user.organization_id
        runs = PayrollRun.where(organization_id: organization_id).order(created_at: :desc)
        render json: runs.map { |run| payroll_run_json(run) }
      end

      def show
        scope = PayrollRun.includes(payroll_items: :employee)
        scope = scope.where(organization_id: current_user.organization_id) unless current_user.super_admin?
        run = scope.find(params[:id])
        render json: payroll_run_json(run).merge(
          items: run.payroll_items.map { |item| { id: item.id, employee: item.employee.email, status: item.status, gross_minor: item.gross_minor, deductions_minor: item.deductions_minor, net_minor: item.net_minor } }
        )
      end

      def create
        organization_id = current_user.super_admin? ? params[:organization_id] : current_user.organization_id
        return render json: { error: { code: "forbidden", message: "HR or higher access required" } }, status: :forbidden unless current_user.hr? || current_user.admin? || current_user.super_admin?

        run = PayrollRun.create!(organization_id: organization_id, period: params[:period], run_type: params.fetch(:run_type, "regular"))
        PayrollPreparationService.call(run)
        run.recalculate_totals!
        render json: payroll_run_json(run), status: :created
      rescue ActiveRecord::RecordNotUnique
        render json: { error: { code: "run_already_exists", message: "A run already exists for this organization, period, and type" } }, status: :conflict
      end

      def submit
        return render json: { error: { code: "forbidden", message: "HR or higher access required" } }, status: :forbidden unless current_user.hr? || current_user.admin? || current_user.super_admin?

        run = PayrollRun.find(params[:id])
        run.update!(status: :submitted)
        render json: payroll_run_json(run)
      end

      def approve
        return render json: { error: { code: "forbidden", message: "Administrator or super administrator access required" } }, status: :forbidden unless current_user.admin? || current_user.super_admin?

        run = PayrollRun.find(params[:id])
        run.update!(status: :approved)
        render json: payroll_run_json(run)
      end

      def lock
        return render json: { error: { code: "forbidden", message: "Administrator or super administrator access required" } }, status: :forbidden unless current_user.admin? || current_user.super_admin?

        run = PayrollRun.find(params[:id])
        run.lock!(approver: params[:approved_by_id].present? ? Employee.find(params[:approved_by_id]) : nil)
        render json: payroll_run_json(run)
      end

      private

      def payroll_run_json(run)
        { id: run.id, organization_id: run.organization_id, period: run.period, run_type: run.run_type, status: run.status, headcount: run.headcount, gross_minor: run.gross_minor, deductions_minor: run.deductions_minor, employer_cost_minor: run.employer_cost_minor, net_minor: run.net_minor }
      end
    end
  end
end
