class BoundariesController < ApplicationController
  before_action :authenticate_user!
  before_action :models_only

  def edit
  end

  def update
    answers = params.fetch(:boundaries, {}).permit(*Boundaries::ITEMS.keys).to_h
    current_user.update!(boundaries: Boundaries.clean_levels(answers), boundaries_updated_at: Time.current)
    redirect_to edit_boundaries_path, notice: "Boundaries saved. Photographers will see them on your profile."
  end

  private

  def models_only
    redirect_to root_path, alert: "Boundaries are set by models." unless current_user.model_role?
  end
end