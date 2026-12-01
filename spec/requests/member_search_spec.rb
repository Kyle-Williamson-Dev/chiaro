require "rails_helper"

RSpec.describe "Member search", type: :request do
  def member(name, role, city: nil, types: [], approved: true)
    attrs = { email: "#{name}@example.com", password: "password123", role: role }
    attrs.merge!(approved ? { approval_status: :approved }
                          : { portfolio_url: "https://example.com/#{name}",
                              application_note: "Waiting on approval but eager to start shooting." })
    User.create!(attrs).tap { |u| u.profile.update!(display_name: name.capitalize, city: city, shoot_types: types) }
  end

  let(:searcher) { member("searcher", :photographer) }

  it "shows approved models to a photographer, and nobody else" do
    member("Anouk", :model)
    member("Pending", :model, approved: false)
    member("Otherphoto", :photographer)

    sign_in searcher
    get members_path

    expect(response.body).to include("Anouk")
    expect(response.body).not_to include("Pending")
    expect(response.body).not_to include("Otherphoto")
  end

  it "filters by city" do
    member("Denverite", :model, city: "Denver")
    member("Austinite", :model, city: "Austin")

    sign_in searcher
    get members_path(city: "denver")

    expect(response.body).to include("Denverite")
    expect(response.body).not_to include("Austinite")
  end

  it "filters by shoot type" do
    member("Boudoirone", :model, types: ["boudoir"])
    member("Portraitone", :model, types: ["portrait"])

    sign_in searcher
    get members_path(shoot_type: "boudoir")

    expect(response.body).to include("Boudoirone")
    expect(response.body).not_to include("Portraitone")
  end

  it "searches by name" do
    member("Marisol", :model)
    member("Genevieve", :model)

    sign_in searcher
    get members_path(q: "mari")

    expect(response.body).to include("Marisol")
    expect(response.body).not_to include("Genevieve")
  end
end