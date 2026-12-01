class Connection < ApplicationRecord
  belongs_to :requester, class_name: "User"
  belongs_to :recipient, class_name: "User"

  enum :status, { pending: 0, accepted: 1, declined: 2 }

  scope :between, ->(a, b) { where(requester: a, recipient: b).or(where(requester: b, recipient: a)) }
  scope :involving, ->(user) { where("requester_id = :id OR recipient_id = :id", id: user.id) }

  validate :not_yourself
  validate :model_and_photographer
  validate :both_approved, on: :create
  validate :not_already_connected, on: :create

  def party?(user)
    user == requester || user == recipient
  end

  def other_party_for(user)
    user == requester ? recipient : requester
  end

  def accept!
    update!(status: :accepted, responded_at: Time.current)
  end

  def decline!
    update!(status: :declined, responded_at: Time.current)
  end

  private

  def not_yourself
    errors.add(:recipient, "can't be yourself") if requester_id == recipient_id
  end

  def model_and_photographer
    roles = [requester&.role, recipient&.role].compact.sort
    errors.add(:base, "Connections are between a model and a photographer") unless roles == %w[model photographer]
  end

  def both_approved
    unless requester&.application_approved? && recipient&.application_approved?
      errors.add(:base, "Both members need to be approved")
    end
  end

  def not_already_connected
    if requester && recipient && Connection.between(requester, recipient).exists?
      errors.add(:base, "There's already a connection with this member")
    end
  end
end
