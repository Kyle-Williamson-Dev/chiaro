require "rails_helper"

RSpec.describe "Workshops", type: :request do
  let(:host)         { User.create!(email: "ws-host@example.com", password: "password123", approval_status: :approved, role: :model) }
  let(:photographer) { User.create!(email: "ws-p@example.com", password: "password123", approval_status: :approved, role: :photographer) }
  let(:other)        { User.create!(email: "ws-p2@example.com", password: "password123", approval_status: :approved, role: :photographer) }
  let(:workshop) do
    Workshop.create!(host: host, title: "Window light", description: "Soft light figure study.",
                     shoot_type: Profile::SHOOT_TYPES.first, starts_at: 1.week.from_now, capacity: 1,
                     price: 150, location_area: "RiNo, Denver", address: "123 Secret St",
                     status: :published)
  end

  it "keeps a model without enough credits from hosting" do
    sign_in host
    expect {
      post workshops_path, params: { workshop: { title: "Nope", description: "Not yet eligible.",
        shoot_type: Profile::SHOOT_TYPES.first, starts_at: 1.week.from_now, capacity: 2,
        price: 0, location_area: "Denver", address: "1 Main St" } }
    }.not_to change(Workshop, :count)
  end

  it "hides the address until a photographer reserves" do
    sign_in photographer
    get workshop_path(workshop)
    expect(response.body).not_to include("123 Secret St")

    post reserve_workshop_path(workshop)
    get workshop_path(workshop)
    expect(response.body).to include("123 Secret St")
  end

  it "won't overbook a full workshop" do
    workshop.spots.create!(photographer: other)
    sign_in photographer
    expect { post reserve_workshop_path(workshop) }.not_to change(WorkshopSpot, :count)
  end

  it "lets a photographer give up a spot and rejoin" do
    sign_in photographer
    post reserve_workshop_path(workshop)
    post leave_workshop_path(workshop)
    expect(workshop.reload.spots_left).to eq(1)

    post reserve_workshop_path(workshop)
    expect(workshop.reload).to be_attending(photographer)
  end

  it "keeps drafts private to the host" do
    workshop.draft!
    sign_in photographer
    get workshop_path(workshop)
    expect(response).to redirect_to(root_path).or redirect_to(bookings_path)
  end

  it "shows published workshops on the host's profile, but not drafts" do
    workshop # creates the published one
    Workshop.create!(host: host, title: "Secret draft", description: "Not ready yet.",
                     shoot_type: Profile::SHOOT_TYPES.first, starts_at: 2.weeks.from_now, capacity: 2,
                     price: 100, location_area: "Denver", address: "9 Hidden Ln", status: :draft)

    sign_in photographer
    get profile_path(host.profile)
    expect(response.body).to include("Window light")
    expect(response.body).not_to include("Secret draft")
  end

  it "saves and shows the time in the workshop's own time zone" do
    sign_in host
    patch workshop_path(workshop), params: { workshop: {
      time_zone: "Pacific Time (US & Canada)", starts_at: "2027-01-10T18:00"
    } }

    expect(workshop.reload.starts_at.utc.hour).to eq(2) # 6pm Pacific is 2am UTC the next day
    get workshop_path(workshop)
    expect(response.body).to include("6:00 PM PST")
  end
  
end