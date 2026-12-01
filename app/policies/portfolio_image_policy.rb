class PortfolioImagePolicy < ApplicationPolicy
  def show?
    record.profile.photo_visible_to?(record, user)
  end

  def update?
    record.profile.user == user
  end

  def destroy?
    update?
  end
end