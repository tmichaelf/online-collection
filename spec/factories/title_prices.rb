FactoryBot.define do
  factory :title_price do
    title
    source { "manual" }
    condition { "complete" }
    amount_cents { 4500 }
  end
end
