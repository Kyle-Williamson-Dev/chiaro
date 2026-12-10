class CastingCall < ApplicationRecord
  MAX_SPOTS      = 10
  MAX_DAYS       = 60
  MAX_IMAGES     = 6
  RATE_MAX_CENTS = 1_000_000 # $10,000

  belongs_to :user
  has_many :applications, class_name: "CallApplication", dependent: :destroy
  has_many_attached :mood_board

  enum :kind, { one_on_one: 0, small_group: 1 }
  enum :rate_unit, { hourly: 0, flat: 1 }, prefix: :rate
  enum :status, { accepting: 0, filled: 1, closed: 2 }

  before_validation :tidy

  validates :title, presence: true, length: { maximum: 100 }
  validates :description, presence: true, length: { maximum: 2000 }
  validates :metro, inclusion: { in: Metros::ALL, message: "isn't on the list" }
  validates :starts_on, :ends_on, presence: true
  validates :spots, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: MAX_SPOTS }
  validates :rate_cents, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: RATE_MAX_CENTS,
                                         message: "must be more than $0. Every shoot on Chiaro is paid." }
  validate :poster_can_post
  validate :dates_make_sense, on: :create
  validate :mood_board_is_images

  scope :live, -> { accepting.where("ends_on >= ?", Date.current) }

  def self.human_attribute_name(attr, options = {})
    { "metro" => "City", "rate_cents" => "Rate", "starts_on" => "Start date",
      "ends_on" => "End date", "mood_board" => "Mood board" }[attr.to_s] || super
  end

  # Live calls a member can see: approved posters of the opposite role (admins see everything).
  def self.for_viewer(viewer)
    scope = live.joins(:user).merge(User.application_approved).where.not(user_id: viewer.id)
    return scope if viewer.admin_role?

    scope.merge(User.where(role: viewer.photographer_role? ? :model : :photographer))
  end

  # The form takes dollars; the database stores cents.
  def rate
    rate_cents && rate_cents / 100.0
  end

  def rate=(value)
    cleaned = value.to_s.delete(",$ ")
    self.rate_cents = cleaned.present? ? (BigDecimal(cleaned) * 100).round : nil
  rescue ArgumentError
    self.rate_cents = nil
  end

  def rate_label
    Rates.label(rate_cents, rate_unit)
  end

  def seeking
    user.model_role? ? "photographer" : "model"
  end

  def opposite?(viewer)
    [viewer.role, user.role].sort == %w[model photographer]
  end

  def visible_to?(viewer)
    viewer == user || viewer.admin_role? || opposite?(viewer)
  end

  def spots_left
    spots - applications.accepted.count
  end

  def open_for_applications?
    accepting? && ends_on >= Date.current && spots_left.positive?
  end

  def status_label
    return "Closed" if accepting? && ends_on < Date.current
    accepting? ? "Open" : status.humanize
  end

  def format_label
    one_on_one? ? "One-on-one" : "Group · #{spots} spots"
  end

  def application_from(viewer)
    applications.find_by(applicant: viewer)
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

  def tidy
    self.spots = 1 if one_on_one?
    self.ends_on = starts_on if ends_on.blank?
    self.planned = Boundaries.clean(planned)
  end

  def poster_can_post
    errors.add(:base, "Only models and photographers can post calls") unless user&.model_role? || user&.photographer_role?
  end

  def dates_make_sense
    return unless starts_on && ends_on
    errors.add(:ends_on, "must be on or after the start date") if ends_on < starts_on
    errors.add(:starts_on, "must be today or later") if starts_on < Date.current
    errors.add(:starts_on, "must be within the next year") if starts_on > Date.current + 1.year
    errors.add(:base, "Calls can cover up to #{MAX_DAYS} days") if (ends_on - starts_on).to_i > MAX_DAYS
  end

  def mood_board_is_images
    errors.add(:mood_board, "can have up to #{MAX_IMAGES} images") if mood_board.size > MAX_IMAGES
    if mood_board.any? { |file| !file.content_type.to_s.start_with?("image/") }
      errors.add(:mood_board, "can only contain images")
    end
  end
end