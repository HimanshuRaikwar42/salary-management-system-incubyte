require "rails_helper"

RSpec.describe Ability do
  subject(:ability) { described_class.new(user) }

  context "with an HR user" do
    let(:user) { build(:user, role: :hr) }

    it "grants HR-level access but not administrative access" do
      expect(ability.can?(:hr_access, :api)).to be(true)
      expect(ability.can?(:admin_access, :api)).to be(false)
      expect(ability.can?(:super_admin_access, :api)).to be(false)
    end
  end

  context "with an organization admin" do
    let(:user) { build(:user, :admin) }

    it "grants HR and admin access but not super-admin access" do
      expect(ability.can?(:hr_access, :api)).to be(true)
      expect(ability.can?(:admin_access, :api)).to be(true)
      expect(ability.can?(:super_admin_access, :api)).to be(false)
    end
  end

  context "with an employee user" do
    let(:employee) { build(:employee) }
    let(:user) { build(:user, role: :employee, employee: employee, organization: employee.organization) }

    it "grants self-service access only while the linked employee is active" do
      expect(ability.can?(:employee_self_service, :api)).to be(true)
      user.employee.employment_status = :separated
      expect(described_class.new(user).can?(:employee_self_service, :api)).to be(false)
    end
  end
end
