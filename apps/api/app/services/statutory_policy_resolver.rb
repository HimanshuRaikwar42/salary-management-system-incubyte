class StatutoryPolicyResolver
  Result = Struct.new(
    :policy, :employee_pf_minor, :employer_pf_minor, :employee_esic_minor,
    :employer_esic_minor, :pt_minor, :tds_minor, :employee_deductions_minor,
    :employer_cost_extra_minor, keyword_init: true
  )

  def self.call(organization:, employee:, basic_minor:, gross_minor:, period_date:, policy: :lookup)
    new(organization:, employee:, basic_minor:, gross_minor:, period_date:, policy:).call
  end

  def initialize(organization:, employee:, basic_minor:, gross_minor:, period_date:, policy:)
    @organization = organization
    @employee = employee
    @basic_minor = basic_minor.to_i
    @gross_minor = gross_minor.to_i
    @period_date = period_date
    @policy = policy
  end

  def call
    policy = @policy == :lookup ? StatutoryPolicy.current_for(@organization, @period_date) : @policy
    profile = @employee.salary_profile
    employee_pf = employer_pf = employee_esic = employer_esic = pt = tds = 0

    if policy
      if policy.pf_enabled && profile&.pf_applicable
        wage = policy.pf_wage_ceiling_minor.to_i.positive? ? [@basic_minor, policy.pf_wage_ceiling_minor.to_i].min : @basic_minor
        employee_pf = Money::Calculator.percentage(wage, policy.pf_employee_rate)
        employer_pf = Money::Calculator.percentage(wage, policy.pf_employer_rate)
      end

      if policy.esic_enabled && profile&.esic_applicable && (policy.esic_wage_ceiling_minor.to_i.zero? || @gross_minor <= policy.esic_wage_ceiling_minor.to_i)
        employee_esic = Money::Calculator.percentage(@gross_minor, policy.esic_employee_rate)
        employer_esic = Money::Calculator.percentage(@gross_minor, policy.esic_employer_rate)
      end

      if policy.pt_enabled && @gross_minor >= policy.pt_threshold_minor.to_i
        pt = policy.pt_amount_minor.to_i
      end

      tds = Money::Calculator.percentage(@gross_minor, policy.tds_rate) if policy.tds_enabled
    else
      wage = [@basic_minor, 15_000_00].min
      employee_pf = Money::Calculator.percentage(wage, 12) if profile.nil? || profile.pf_applicable
      employer_pf = employee_pf
    end

    Result.new(
      policy: policy,
      employee_pf_minor: employee_pf,
      employer_pf_minor: employer_pf,
      employee_esic_minor: employee_esic,
      employer_esic_minor: employer_esic,
      pt_minor: pt,
      tds_minor: tds,
      employee_deductions_minor: employee_pf + employee_esic + pt + tds,
      employer_cost_extra_minor: employer_pf + employer_esic
    )
  end
end
