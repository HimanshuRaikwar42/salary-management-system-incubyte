module Money
  class Calculator
    class << self
      def prorate(amount_minor, payable_days, period_days)
        raise ArgumentError, "period_days must be positive" unless period_days.to_d.positive?
        raise ArgumentError, "payable_days must be non-negative" if payable_days.to_d.negative?

        ((amount_minor.to_d * payable_days.to_d) / period_days.to_d).round(0, :half_up).to_i
      end

      def percentage(amount_minor, percentage, basis_points: false)
        divisor = basis_points ? 10_000.to_d : 100.to_d
        ((amount_minor.to_d * percentage.to_d) / divisor).round(0, :half_up).to_i
      end

      def gross_minus_deductions(gross_minor, *deductions_minor)
        gross_minor.to_i - deductions_minor.sum(&:to_i)
      end
    end
  end
end
