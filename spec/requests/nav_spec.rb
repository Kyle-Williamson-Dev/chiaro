require "rails_helper"

# The "soft pills" nav: links, Inbox pill, and the account menu
# (role, theme toggle, sign out) on every signed-in page.
RSpec.describe "Nav", type: :request do
  let(:member) { User.create!(email: "nav-m@example.com", password: "password123", approval_status: :approved, role: :model) }
  let(:admin) do
    User.create!(email: "nav-a@example.com", password: "password123", approval_status: :approved, role: :photographer)
        .tap { |u| u.update!(role: :admin) }
  end

  it "shows the links, Inbox pill and account menu to a member" do
    sign_in member
    get bookings_path
    expect(response).to have_http_status(:ok)

    body = response.body
    %w[Members Bookings Opportunities Connections].each { |label| expect(body).to include(label) }
    expect(body).to include("Coming to town", "My profile")
    expect(body).to include('class="app-nav-pill"')
    expect(body).to include('class="app-nav-account"')
    expect(body).to include(member.display_name, "Sign out", 'data-controller="theme"')
    expect(body).not_to include("app-nav--admin")
  end

  it "marks the current page's pill" do
    sign_in member
    get bookings_path
    expect(response.body).to include(%(<a aria-current="page" href="#{bookings_path}">Bookings</a>))
  end

  it "gives admins the admin links and the wider-breakpoint class" do
    sign_in admin
    get bookings_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("app-nav--admin", "Applications", "Reports")
  end
end
