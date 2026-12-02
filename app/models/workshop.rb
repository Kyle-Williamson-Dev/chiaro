class Workshop < ApplicationRecord
  MIN_CREDITS_TO_HOST = 3
  MAX_CAPACITY = 20

  belongs_to :host, class_name: "User"

  enum :status, { draft: 0, published: 1, cancelled: 2, completed: 3 }

  has_many :spots, class_name: "WorkshopSpot", dependent: :destroy
  has_many :reserved_spots, -> { reserved }, class_name: "WorkshopSpot"
  has_many :attendees, through: :reserved_spots, source: :photographer

  validates :title, presence: true, length: { maximum: 100 }
  validates :description, presence: true, length: { maximum: 2000 }
  validates :shoot_type, inclusion: { in: Profile::SHOOT_TYPES }
  validates :starts_at, :location_area, :address, presence: true
  validates :capacity, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: MAX_CAPACITY }
  validates :price, numericality: { greater_than_or_equal_to: 0 }
  validate :host_must_be_a_model
  validate :starts_in_the_future, on: :create
  validate :capacity_covers_reserved_spots, on: :update
  validate :time_zone_is_real

  scope :upcoming, -> { where("starts_at > ?", Time.current).order(:starts_at) }

  def self.can_host?(user)
    user.model_role? && user.application_approved? &&
      user.credited_bookings.count >= MIN_CREDITS_TO_HOST
  end

  def spots_left
    capacity - reserved_spots.count
  end

  def full?
    spots_left <= 0
  end

  def attending?(user)
    reserved_spots.exists?(photographer: user)
  end

  # The private address is for the host, photographers holding a spot, and admins.
  def address_visible_to?(user)
    user == host || user.admin_role? || attending?(user)
  end

  def complete!
    update!(status: :completed, completed_at: Time.current)
  end 

  def local_starts_at
    starts_at.in_time_zone(time_zone)
  end

  def starts_at_label
    local_starts_at&.strftime("%A, %B %-d at %-l:%M %p %Z")
  end

  private

  def time_zone_is_real
    errors.add(:time_zone, "isn't a recognized time zone") unless ActiveSupport::TimeZone[time_zone.to_s]
  end

  def host_must_be_a_model
    errors.add(:host, "must be a model") if host && !host.model_role?
  end

  def starts_in_the_future
    errors.add(:starts_at, "must be in the future") if starts_at && starts_at <= Time.current
  end

  def capacity_covers_reserved_spots
    if capacity && capacity < reserved_spots.count
      errors.add(:capacity, "can't go below the #{reserved_spots.count} spots already reserved")
    end
  end
end