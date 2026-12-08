# The chips people can pick when leaving feedback. Which list shows depends on who's being reviewed.
module Endorsements
  FOR_PHOTOGRAPHERS = {
    "respected_boundaries" => "Respected boundaries",
    "felt_safe"            => "Made me feel safe",
    "communication"        => "Clear communication",
    "professional"         => "Professional",
    "direction"            => "Great direction",
    "punctual"             => "On time to the shoot"
  }.freeze

  FOR_MODELS = {
    "professional"       => "Professional",
    "communication"      => "Clear communication",
    "punctual"           => "On time to the shoot",
    "prepared"           => "Prepared",
    "great_to_work_with" => "Great to work with",
    "easy_to_direct"     => "Easy to direct"
  }.freeze

  MIN_PEOPLE = 2 # how many different people must pick a chip before it shows on a profile

  def self.for(user)
    user.photographer_role? ? FOR_PHOTOGRAPHERS : FOR_MODELS
  end

  def self.label(key)
    FOR_PHOTOGRAPHERS[key] || FOR_MODELS[key]
  end

  # Keeps only chips that belong to the person being reviewed, in list order.
  def self.clean(keys, recipient)
    self.for(recipient).keys & Array(keys).map(&:to_s)
  end

  # [[label, number of people], ...] for chips picked by enough different people on credited sessions.
  def self.tally(user)
    rows = Feedback.joins(:booking).merge(Booking.credited)
                   .where("bookings.model_id = :id OR bookings.photographer_id = :id", id: user.id)
                   .where.not(author_id: user.id)
                   .pluck(:author_id, :endorsements)

    people = Hash.new { |hash, key| hash[key] = Set.new }
    rows.each { |author_id, keys| keys.each { |key| people[key] << author_id } }

    self.for(user).filter_map do |key, label|
      count = people[key].size
      [label, count] if count >= MIN_PEOPLE
    end
  end
end