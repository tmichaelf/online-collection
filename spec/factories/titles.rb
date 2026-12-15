FactoryBot.define do
  factory :title do
    sequence(:name) { |n| "Big Box Game #{n}" }
    publisher { "Origin Systems" }
    developer { "Origin Systems" }
    release_year { 1992 }
    genre { "RPG" }
    platform { "MS-DOS" }

    trait :small_box do
      box_format { "small_box" }
      release_year { 2004 }
      platform { "Windows" }
    end
  end
end
