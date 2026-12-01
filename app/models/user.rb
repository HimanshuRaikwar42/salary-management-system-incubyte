class User < ApplicationRecord
  devise :database_authenticatable, :registerable, :recoverable,
         :rememberable, :validatable,
         :jwt_authenticatable, jwt_revocation_strategy: JwtDenylist

  belongs_to :organization, optional: true
  belongs_to :employee, optional: true

  enum :role, { hr: 0, admin: 1, super_admin: 2, employee: 3 }

  validates :email, presence: true, uniqueness: true
  validates :organization_id, presence: true, unless: :super_admin?
  validates :employee_id, presence: true, if: :employee?
  validates :employee_id, uniqueness: true, if: :employee?
  validate :employee_belongs_to_organization

  before_create :ensure_jti
  validates :active, inclusion: { in: [ true, false ] }

  def employee_belongs_to_organization
    return unless employee?
    return if employee&.organization_id == organization_id

    errors.add(:employee, "must belong to the same organization")
  end

  def ensure_jti
    self.jti ||= SecureRandom.uuid
  end

  def can_manage_payroll?
    admin? || super_admin?
  end

  def can_approve_payroll?
    admin? || super_admin?
  end
end
