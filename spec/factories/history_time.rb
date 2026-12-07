FactoryBot.define do
  factory :history_time_publication, class: "HistoryTime::Publication" do
    sequence(:name) { |n| "History Magazine #{n}" }
    slug { name.parameterize }
    publisher { "Karwansaray Publishers" }
    shop_product_type { "#{name} single issue" }
  end

  factory :history_time_issue, class: "HistoryTime::Issue" do
    association :publication, factory: :history_time_publication
    sequence(:issue_number)
    volume { nil }
    number { HistoryTime::Issue.number_from(volume:, issue_number:) }
    name { "#{publication.name} #{number}" }
    slug { number.parameterize }
    sequence(:shop_product_id) { |n| 1_000_000 + n }
  end

  factory :history_time_copy, class: "HistoryTime::Copy" do
    user
    association :issue, factory: :history_time_issue
  end
end
