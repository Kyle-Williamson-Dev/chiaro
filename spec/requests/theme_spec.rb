require "rails_helper"

# The theme script must be in every layout's <head> (so no page flashes the
# wrong theme), and the Dark / Light / Match device toggle must render.
RSpec.describe "Theme", type: :request do
  let(:user) { User.create!(email: "theme-m@example.com", password: "password123", approval_status: :approved, role: :model) }

  def expect_theme_script
    expect(response.body).to include("chiaro-theme")
    head = response.body[/<head>.*<\/head>/m]
    expect(head).to include("data-theme")
  end

  def expect_theme_toggle
    expect(response.body).to include('data-controller="theme"')
    expect(response.body).to include("Match device")
  end

  it "landing page sets the theme and shows the footer toggle" do
    get root_path
    expect(response).to have_http_status(:ok)
    expect_theme_script
    expect_theme_toggle
  end

  it "sign-in page sets the theme" do
    get new_user_session_path
    expect(response).to have_http_status(:ok)
    expect_theme_script
  end

  it "sign-up page sets the theme" do
    get new_user_registration_path
    expect(response).to have_http_status(:ok)
    expect_theme_script
  end

  it "app pages set the theme and show the toggle in the nav menu" do
    sign_in user
    get bookings_path
    expect(response).to have_http_status(:ok)
    expect_theme_script
    expect_theme_toggle
  end
end
