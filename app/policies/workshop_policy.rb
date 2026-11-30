class WorkshopPolicy < ApplicationPolicy
  def index?
    user.present?
  end

  def show?
    host_or_admin? || !record.draft?
  end

  def new?
    create?
  end

  def create?
    Workshop.can_host?(user)
  end

  def edit?
    update?
  end

  def update?
    record.host == user && (record.draft? || record.published?)
  end

  def publish?
    update? && record.draft?
  end

  def cancel?
    host_or_admin? && (record.draft? || record.published?)
  end

  def complete?
    record.host == user && record.published? && record.starts_at <= Time.current
  end

  def mark_no_show?
    record.host == user && (record.published? || record.completed?) &&
      record.starts_at <= Time.current
  end
  
  # Approved photographers, published and upcoming, room left, not already in, no feedback owed.
  def reserve?
    user.photographer_role? &&
      user.application_approved? &&
      record.published? &&
      record.starts_at > Time.current &&
      !record.full? &&
      !record.attending?(user) &&
      !user.has_pending_feedback?
  end

  def leave?
    record.attending?(user) && record.starts_at > Time.current
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.all if user.admin_role?
      scope.where(status: :published).or(scope.where(host: user))
    end
  end

  private

  def host_or_admin?
    record.host == user || user.admin_role?
  end
end