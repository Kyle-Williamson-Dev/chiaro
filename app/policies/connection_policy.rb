class ConnectionPolicy < ApplicationPolicy
  def index?
    user.present?
  end

  def create?
    user.application_approved? && record.recipient != user
  end

  def accept?
    record.recipient == user && record.pending?
  end

  def decline?
    accept?
  end

  # Withdraw your own pending request, or remove an accepted connection from either side.
  def destroy?
    (record.pending? && record.requester == user) ||
      (record.accepted? && record.party?(user))
  end
end