class WorkshopSpot < ApplicationRecord
  belongs_to :workshop
  belongs_to :photographer, class_name: "User"

  enum :status, { reserved: 0, cancelled: 1 }

  validates :photographer_id, uniqueness: { scope: :workshop_id }
  validate :photographer_must_be_a_photographer
  validate :workshop_must_have_room, on: :create

  def cancel!
    update!(status: :cancelled, cancelled_at: Time.current)
  end

  private

  def photographer_must_be_a_photographer
    errors.add(:photographer, "must be a photographer") if photographer && !photographer.photographer_role?
  end

  def workshop_must_have_room
    errors.add(:workshop, "is full") if workshop&.full?
  end
end