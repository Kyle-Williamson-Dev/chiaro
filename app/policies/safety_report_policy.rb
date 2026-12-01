class SafetyReportPolicy < ApplicationPolicy

  def new?
    create?
  end

  # Someone on the booking or workshop spot, once per session.
  def create?
    party? && !SafetyReport.exists?(reporter: user, booking: record.booking, workshop_spot: record.workshop_spot)
  end

  # Only admins ever read reports.
  def index?
    user.admin_role?
  end 

  def show?
    user.admin_role?
  end

  def review?
    user.admin_role?
  end

  private

  def party?
    if record.booking
      [record.booking.model_id, record.booking.photographer_id].include?(user.id)
    elsif record.workshop_spot
      record.workshop_spot.party?(user)
    else
      false
    end
  end
end