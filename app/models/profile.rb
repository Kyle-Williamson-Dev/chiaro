class Profile < ApplicationRecord
  SHOOT_TYPES  = %w[boudoir fine_art_nude implied portrait].freeze

  belongs_to :user
  has_one_attached :avatar
  has_many :photos, -> { order(:position, :id) }, class_name: "PortfolioImage", dependent: :destroy

  before_validation { self.shoot_types = Array(shoot_types).compact_blank }

  validates :display_name, presence: true, length: { maximum: 60 }
  validates :bio, length: { maximum: 1000 }
  validates :metro, inclusion: { in: Metros::ALL }, allow_blank: true
  validate :shoot_types_are_known

  # The whole portfolio: the owner, admins, anyone viewing a photographer,
  # and photographers connected to this model.
  def full_portfolio_visible_to?(viewer)
    viewer == user || viewer.admin_role? || !user.model_role? || viewer.connected_with?(user)
  end

  def visible_photos_for(viewer)
    full_portfolio_visible_to?(viewer) ? photos : photos.previews
  end

  def photo_visible_to?(photo, viewer)
    photo.profile_id == id && (photo.preview? || full_portfolio_visible_to?(viewer))
  end

  private

  def shoot_types_are_known
    unknown = shoot_types - SHOOT_TYPES
    errors.add(:shoot_types, "contain unknown values: #{unknown.join(', ')}") if unknown.any?
  end
end