require "rails_helper"

RSpec.describe "Member approval", type: :request do
  let(:admin) do
    User.create!(email: "admin@example.com", password: "password123",
                 role: :photographer, approval_status: :approved).tap { |u| u.update!(role: :admin) }
  end
  let(:member) do
    User.create!(email: "member@example.com", password: "password123",
                 role: :photographer, approval_status: :approved)
  end
  let(:applicant) do
    User.create!(email: "new@example.com", password: "password123", role: :model,
                 portfolio_url: "https://instagram.com/newmodel",
                 application_note: "Three years of fine art nude work, looking for vetted photographers.")
  end

  it "starts sign-ups as pending" do
    post user_registration_path, params: { user: {
      email: "fresh@example.com", password: "password123", password_confirmation: "password123",
      role: "model", portfolio_url: "https://instagram.com/fresh",
      application_note: "I want to build a fine art portfolio with photographers I can trust."
    } }
    expect(User.find_by(email: "fresh@example.com")).to be_application_pending
  end

  it "keeps a pending applicant out of the app" do
    sign_in applicant
    get bookings_path
    expect(response).to redirect_to(new_user_session_path)
  end

  it "lets an admin approve an applicant" do
    sign_in admin
    post approve_admin_member_path(applicant)
    expect(applicant.reload).to be_application_approved
  end

  it "blocks non-admins from approving" do
    sign_in member
    post approve_admin_member_path(applicant)
    expect(applicant.reload).to be_application_pending
  end
end