require "rails_helper"

RSpec.describe "Portfolio privacy", type: :request do
  let(:model)        { User.create!(email: "pp-m@example.com", password: "password123", approval_status: :approved, role: :model) }
  let(:photographer) { User.create!(email: "pp-p@example.com", password: "password123", approval_status: :approved, role: :photographer) }

  def add_photo(profile, preview: false)
    profile.photos.create!(preview: preview, image: fixture_file_upload("photo.jpg", "image/jpeg"))
  end

  let!(:preview_photo) { add_photo(model.profile, preview: true) }
  let!(:private_photo) { add_photo(model.profile) }

  it "shows an unconnected photographer only the previews" do
    sign_in photographer
    get profile_path(model.profile)

    expect(response.body).to include(portfolio_photo_path(preview_photo, size: :thumb))
    expect(response.body).not_to include(portfolio_photo_path(private_photo, size: :thumb))
    expect(response.body).to include("1 more photo visible once you're connected")
  end

  it "won't serve a private photo to an unconnected photographer, even by direct link" do
    sign_in photographer
    get portfolio_photo_path(private_photo, size: :full)
    expect(response).to redirect_to(root_path)
  end

  it "serves the full portfolio once connected" do
    Connection.create!(requester: photographer, recipient: model, status: :accepted)
    sign_in photographer
    get portfolio_photo_path(private_photo, size: :full)
    expect(response.location).to include("/rails/active_storage")
  end

  it "limits a model to six previews" do
    5.times { add_photo(model.profile, preview: true) }
    seventh = model.profile.photos.new(preview: true, image: fixture_file_upload("photo.jpg", "image/jpeg"))
    expect(seventh).not_to be_valid
  end

  it "only lets the owner change or delete a photo" do
    sign_in photographer
    delete portfolio_photo_path(private_photo)
    expect(PortfolioImage.exists?(private_photo.id)).to be true
  end
end