module Admin
  class MembersController < ApplicationController
    before_action :authenticate_user!
    before_action :require_admin
    before_action :set_member, only: [:approve, :decline]

    def index
      @pending = User.application_pending.includes(:profile).order(:created_at)
    end

    def approve
      unless @member.age_confirmed?
        return redirect_to admin_members_path,
          alert: "#{@member.display_name} hasn't confirmed they're 18 or older, so they can't be approved."
      end

      @member.update!(approval_status: :approved, approved_at: Time.current)
      redirect_to admin_members_path, notice: "#{@member.display_name} approved."
    end

    def decline
      @member.application_declined!
      redirect_to admin_members_path, notice: "#{@member.display_name} declined."
    end

    private

    def require_admin
      raise Pundit::NotAuthorizedError unless current_user.admin_role?
    end

    def set_member
      @member = User.find(params[:id])
    end
  end
end