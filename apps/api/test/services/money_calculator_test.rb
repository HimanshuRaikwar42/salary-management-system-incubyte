require "test_helper"

class MoneyCalculatorTest < ActiveSupport::TestCase
  test "prorates exact minor units with half-up rounding" do
    assert_equal 3333, Money::Calculator.prorate(10_000, 10, 30)
  end

  test "calculates percentage in basis points" do
    assert_equal 125, Money::Calculator.percentage(10_000, 125, basis_points: true)
  end

  test "calculates net salary without float arithmetic" do
    assert_equal 7_500, Money::Calculator.gross_minus_deductions(10_000, 1_500, 1_000)
  end
end
