require "rails_helper"

RSpec.describe SendFeedbackRemindersJob, "for workshops" do
  let(:host)         { User.create!(email: "wr-h@example.com", password: "password123", approval_status: :approved, role: :model) }
  let(:photographer) { User.create!(email: "wr-p@example.com", password: "password123", approval_status: :approved, role: :photographer) }
  let(:workshop) do
    Workshop.create!(host: host, title: "Window light", description: "Small group figure study.",
                     shoot_type: Profile::SHOOT_TYPES.first, starts_at: 1.week.from_now, capacity: 4,
                     price: 100, location_area: "Denver", address: "1 Light St", status: :published)
  end
  let!(:spot) { workshop.spots.create!(photographer: photographer) }

  before do
    workshop.update_columns(starts_at: 4.days.ago, status: "completed", completed_at: 3.days.ago)
    ActionMailer::Base.deliveries.clear
  end

  it "reminds both sides on a reminder day" do
    described_class.perform_now
    expect(ActionMailer::Base.deliveries.map(&:to).flatten).to contain_exactly(host.email, photographer.email)
  end

  it "skips whoever already posted" do
    spot.feedbacks.create!(author: photographer, rating: 5, comment: "Great light and a safe set.")
    described_class.perform_now
    expect(ActionMailer::Base.deliveries.map(&:to).flatten).to eq([host.email])
  end
end