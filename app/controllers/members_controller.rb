class MembersController < ApplicationController
  before_action :authenticate_user!

  ROLES = %w[model photographer].freeze

  def index
    @role = ROLES.include?(params[:role]) ? params[:role] : default_role

    members = User.application_approved
                  .where(role: @role)
                  .where.not(id: current_user.id)
                  .joins(:profile)
                  .includes(profile: { avatar_attachment: :blob })

    if params[:q].present?
      members = members.where("profiles.display_name ILIKE ?", "%#{User.sanitize_sql_like(params[:q].strip)}%")
    end
    if params[:city].present?
      members = members.where("profiles.city ILIKE ?", "%#{User.sanitize_sql_like(params[:city].strip)}%")
    end
    if Profile::SHOOT_TYPES.include?(params[:shoot_type])
      members = members.where("? = ANY(profiles.shoot_types)", params[:shoot_type])
    end

    @members = members.order("profiles.display_name").limit(60)

    # The other person's id => connection status, so each card can show a badge without extra queries.
    @connection_status = Connection.involving(current_user)
      .pluck(:requester_id, :recipient_id, :status)
      .to_h { |req, rec, status| [req == current_user.id ? rec : req, status] }
  end

  private

  def default_role
    current_user.photographer_role? ? "model" : "photographer"
  end
end