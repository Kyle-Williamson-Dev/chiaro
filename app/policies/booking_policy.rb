class BookingPolicy < ApplicationPolicy
  def create?
    !user.has_pending_feedback?
  end

  def show?
    party?
  end

  def index?
    true
  end

  def confirm?
    party? && user != record.requester
  end

  def complete?
    party?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      # Only bookings where the current user is the model or the photographer.
      scope.where(model_id: user.id).or(scope.where(photographer_id: user.id))
    end
  end

  def cancel?
    record.model_id == user.id || record.photographer_id == user.id
  end

  def update_chaperone?
    record.model == user && (record.requested? || record.confirmed?)
  end

  def acknowledge_chaperone?
    record.photographer == user && record.chaperone? &&
      record.chaperone_acknowledged_at.nil? && (record.requested? || record.confirmed?)
  end

  def update_plan?
    (record.model == user || record.photographer == user) && record.requested?
  end

  def deliver?
    record.photographer == user && record.delivery_open? && record.session_started?
  end

  def update_delivery?
    record.photographer == user && record.delivery_open? && !record.delivered?
  end

  def rate_delivery?
    record.model == user && record.delivered? && record.model_on_time.nil?
  end

  private

  def party?
    user == record.model || user == record.photographer
  end
end