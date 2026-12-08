class Trip < ApplicationRecord
  MAX_UPCOMING = 10 # per person
  MAX_DAYS     = 60 # longest single trip

  belongs_to :user

  validates :metro, inclusion: { in: Metros::ALL, message: "isn't on the list" }
  validates :starts_on, :ends_on, presence: true
  validates :note, length: { maximum: 280 }
  validate :dates_make_sense, on: :create
  validate :not_too_many, on: :create

  scope :upcoming, -> { where("ends_on >= ?", Date.current) }

  def self.human_attribute_name(attr, options = {})
    attr.to_s == "metro" ? "City" : super
  end

  # Upcoming trips a member can see: approved people of the opposite role (admins see everyone).
  def self.for_viewer(viewer)
    scope = upcoming.joins(:user).merge(User.application_approved).where.not(user_id: viewer.id)
    return scope if viewer.admin_role?

    opposite = viewer.photographer_role? ? :model : :photographer
    scope.merge(User.where(role: opposite))
  end

  def dates_label
    if starts_on == ends_on
      starts_on.strftime("%b %-d, %Y")
    elsif starts_on.year == ends_on.year
      "#{starts_on.strftime('%b %-d')} – #{ends_on.strftime('%b %-d, %Y')}"
    else
      "#{starts_on.strftime('%b %-d, %Y')} – #{ends_on.strftime('%b %-d, %Y')}"
    end
  end

  private

  def dates_make_sense
    return unless starts_on && ends_on
    errors.add(:ends_on, "must be on or after the start date") if ends_on < starts_on
    errors.add(:ends_on, "must be today or later") if ends_on < Date.current
    errors.add(:starts_on, "must be within the next year") if starts_on > Date.current + 1.year
    errors.add(:base, "Trips can be up to #{MAX_DAYS} days long") if (ends_on - starts_on).to_i > MAX_DAYS
  end

  def not_too_many
    return unless user
    if Trip.upcoming.where(user: user).count >= MAX_UPCOMING
      errors.add(:base, "You can have up to #{MAX_UPCOMING} upcoming trips")
    end
  end
end