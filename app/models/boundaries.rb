# The fixed checklist models answer and shoot plans are checked against.
# To add an item later, add a key and label here. Existing answers keep working.
module Boundaries
  LEVELS   = { "yes" => "Yes", "ask" => "Ask first", "no" => "No" }.freeze
  VERDICTS = { "yes" => "Within limits", "ask" => "Ask first", "no" => "Outside limits" }.freeze

  GROUPS = {
    "Exposure" => {
      "lingerie"   => "Lingerie or boudoir",
      "sheer"      => "Sheer or wet fabric",
      "implied"    => "Implied nude (covered by pose, hands or props)",
      "topless"    => "Topless",
      "nude"       => "Full nude, artistic posing",
      "open_poses" => "Open poses"
    },
    "Identity" => {
      "face_nude"   => "Face visible in nude images",
      "tattoos"     => "Tattoos or birthmarks visible",
      "credit_name" => "Tagged or named when posted"
    },
    "On set" => {
      "hands_on"        => "Hands-on posing adjustments",
      "crew"            => "Assistant or crew present",
      "other_model"     => "Posing with another model",
      "home_studio"     => "Shooting at the photographer's home",
      "outdoor_private" => "Outdoors on private land",
      "outdoor_public"  => "Outdoors in remote public places"
    },
    "Techniques" => {
      "body_paint" => "Body paint, oils or powder",
      "water"      => "Water, bath or wet work",
      "rope"       => "Rope (shibari)",
      "bts_video"  => "Behind-the-scenes video",
      "nude_video" => "Nude video"
    },
    "Editing & use" => {
      "use_portfolio"    => "Photographer's portfolio and website",
      "use_social"       => "Social media (censored where required)",
      "use_subscription" => "Subscription sites like Patreon",
      "use_print"        => "Prints, books and exhibitions",
      "use_publication"  => "Magazines, contests and publications",
      "use_outtakes"     => "Unedited images or outtakes shared",
      "body_retouch"     => "Retouching to body shape",
      "ai_edits"         => "AI-generated edits"
    }
  }.freeze

  ITEMS = GROUPS.values.reduce(:merge).freeze

  def self.label(key)
    ITEMS[key.to_s]
  end

  # Keeps only real items, in checklist order.
  def self.clean(keys)
    ITEMS.keys & Array(keys).map(&:to_s)
  end

  # Keeps only real items with real answers.
  def self.clean_levels(hash)
    hash.to_h.slice(*ITEMS.keys).select { |_, level| LEVELS.key?(level) }
  end
end