class Ability
  include CanCan::Ability

  def initialize(user)
    return unless user

    can :hr_access, :api if user.hr? || user.admin? || user.super_admin?
    can :admin_access, :api if user.admin? || user.super_admin?
    can :super_admin_access, :api if user.super_admin?
    can :employee_self_service, :api if user.employee? && user.employee&.active?
  end
end
