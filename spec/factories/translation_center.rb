FactoryBot.define do
  factory :user do
    sequence(:email) { |n| "user#{n}@example.com" }
    password { "password123" }

    factory :admin do
      admin { true }
    end
  end

  factory :category, class: "TranslationCenter::Category" do
    sequence(:name) { |n| "category#{n}" }
  end

  factory :translation_key, class: "TranslationCenter::TranslationKey" do
    sequence(:name) { |n| "group.key#{n}" }
  end

  factory :translation, class: "TranslationCenter::Translation" do
    translation_key
    lang { "en" }
    value { "value" }
    association :translator, factory: :user
  end
end
