class PortfolioPhotosController < ApplicationController
  include ActiveStorage::SetCurrent # lets expiring links include the site address
  before_action :authenticate_user!
  before_action :set_photo

  SIZES = {
    "thumb" => { resize_to_limit: [800, 800] },
    "full"  => { resize_to_limit: [2400, 2400] }
  }.freeze

  # Checks permission every time, then hands out a link that dies in 5 minutes.
  def show
    authorize @photo
    variant = @photo.image.variant(SIZES.fetch(params[:size].to_s, SIZES["thumb"]))
    response.headers["Cache-Control"] = "private, no-store"
    redirect_to variant.processed.url(expires_in: 5.minutes, disposition: :inline), allow_other_host: true
  end

  def update
    authorize @photo
    if @photo.update(preview: params[:preview] == "1")
      redirect_to edit_my_profile_path, notice: (@photo.preview? ? "Marked as preview." : "Removed from previews.")
    else
      redirect_to edit_my_profile_path, alert: @photo.errors.full_messages.to_sentence
    end
  end

  def destroy
    authorize @photo
    @photo.destroy!
    redirect_to edit_my_profile_path, notice: "Photo deleted."
  end

  private

  def set_photo
    @photo = PortfolioImage.find(params[:id])
  end
end