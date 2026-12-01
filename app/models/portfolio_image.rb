class PortfolioImage < ApplicationRecord
  MAX_PREVIEWS = 6

  belongs_to :profile
  has_one_attached :image

  scope :previews, -> { where(preview: true) }

  validates :image, presence: true
  validate :image_is_a_photo
  validate :preview_limit, if: :preview?

  private

  def image_is_a_photo
    if image.attached? && !image.content_type.to_s.start_with?("image/")
      errors.add(:image, "must be a photo")
    end
  end

  # Only models have previews, and only up to six.
  def preview_limit
    return unless profile&.user&.model_role?
    if profile.photos.previews.where.not(id: id).count >= MAX_PREVIEWS
      errors.add(:base, "You can mark up to #{MAX_PREVIEWS} photos as preview")
    end
  end
end