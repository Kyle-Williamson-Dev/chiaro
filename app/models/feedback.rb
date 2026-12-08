class Feedback < ApplicationRecord
  belongs_to :booking
  belongs_to :author, class_name: "User"

  validates :rating, presence: true, inclusion: { in: 1..5 }
  validates :comment, presence: true, length: { minimum: 10 }

  before_validation :clean_endorsements
  after_create_commit :try_advance_booking

  # The person this feedback is about.
  def recipient
    author_id == booking.model_id ? booking.photographer : booking.model
  end

  private

  def clean_endorsements
    self.endorsements = Endorsements.clean(endorsements, recipient) if booking && author
  end

  def try_advance_booking
    booking.with_lock do
      booking.credit! if booking.may_credit?
    end
  end
end