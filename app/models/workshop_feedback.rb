class WorkshopFeedback < ApplicationRecord
  belongs_to :workshop_spot
  belongs_to :author, class_name: "User"

  validates :rating, presence: true, inclusion: { in: 1..5 }
  validates :comment, presence: true, length: { minimum: 10 }
  validates :author_id, uniqueness: { scope: :workshop_spot_id }

  after_create_commit :try_credit_spot

  private

  # The second person's feedback credits the spot, same as bookings.
  def try_credit_spot
    workshop_spot.with_lock do
      workshop_spot.credited! if workshop_spot.reserved? && workshop_spot.both_sides_posted?
    end
  end
end