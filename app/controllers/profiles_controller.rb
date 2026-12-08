class ProfilesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_own_profile, only: [:edit, :update]

  def show
    @profile = Profile.find(params[:id])
    authorize @profile
    @credits = @profile.user.credited_bookings
                       .includes(model: :profile, photographer: :profile)
    host = @profile.user
    @workshop_credits = @profile.user.credited_workshop_spots
                        .includes(photographer: :profile, workshop: { host: :profile })
    @workshops =
      if host.model_role?
        scope = host.hosted_workshops.upcoming.where.not(status: :cancelled)
        host == current_user ? scope : scope.where(status: :published)
      else
        Workshop.none
      end

    @photos = @profile.visible_photos_for(current_user).to_a
    @hidden_photo_count = @profile.photos.count - @photos.size
  end

  def edit; end

  def update
    new_photos = Array(params.dig(:profile, :new_photos)).compact_blank

    if @profile.update(profile_params)
      position = @profile.photos.maximum(:position).to_i
      skipped = new_photos.each.with_index(1).count do |file, i|
        !@profile.photos.create(image: file, position: position + i).persisted?
      end

      notice = "Profile updated."
      notice += " #{skipped} file(s) weren't photos and were skipped." if skipped.positive?
      redirect_to profile_path(@profile), notice: notice
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_own_profile
    @profile = current_user.profile
    authorize @profile
  end

  def profile_params
    params.require(:profile).permit(:display_name, :bio, :city, :metro, :instagram,
                                    :boundaries, :avatar, shoot_types: [])
  end
end