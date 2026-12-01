FactoryBot.define do
  factory :user do
    sequence(:username) { |n| "collector#{n}" }
    sequence(:email) { |n| "collector#{n}@example.com" }
    password { "password123" }

    trait :superadmin do
      superadmin { true }
    end
  end
end
