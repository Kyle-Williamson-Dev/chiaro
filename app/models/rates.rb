# Formats a rate like "$150/hr" or "$400 flat".
module Rates
  def self.label(cents, unit)
    return if cents.nil?
    amount = ActiveSupport::NumberHelper.number_to_currency(cents / 100.0, precision: (cents % 100).zero? ? 0 : 2)
    unit.to_s == "flat" ? "#{amount} flat" : "#{amount}/hr"
  end
end