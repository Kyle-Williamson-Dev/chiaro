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
                 application_note: "Three years of fine art nude work, looking for vetted photographers.",
                 age_confirmation: "1", feedback_commitment: "1")
  end

  def sign_up(age: "1")
    post user_registration_path, params: { user: {
      email: "fresh@example.com", password: "password123", password_confirmation: "password123",
      role: "model", portfolio_url: "https://instagram.com/fresh",
      application_note: "I want to build a fine art portfolio with photographers I can trust.",
      age_confirmation: age, feedback_commitment: "1"
    } }
  end

  it "starts sign-ups as pending, with the 18+ confirmation recorded" do
    sign_up
    user = User.find_by(email: "fresh@example.com")
    expect(user).to be_application_pending
    expect(user.age_confirmed_at).to be_present
  end

  it "rejects a sign-up without the 18+ confirmation" do
    sign_up(age: "0")
    expect(User.find_by(email: "fresh@example.com")).to be_nil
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

  it "won't approve anyone without an 18+ confirmation on file" do
    unconfirmed = User.create!(email: "noage@example.com", password: "password123", role: :model,
                               portfolio_url: "https://instagram.com/noage",
                               application_note: "Applied before the checkbox was saved, or skipped the form.")
    sign_in admin
    post approve_admin_member_path(unconfirmed)
    expect(unconfirmed.reload).to be_application_pending
  end

  it "blocks non-admins from approving" do
    sign_in member
    post approve_admin_member_path(applicant)
    expect(applicant.reload).to be_application_pending
  end
end