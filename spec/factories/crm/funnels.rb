# frozen_string_literal: true

FactoryBot.define do
  factory :funnel do
    account
    sequence(:name) { |n| "Funnel #{n}" }
    stages { [association(:funnel_stage, funnel: instance)] }
  end

  factory :funnel_stage do
    funnel
    name { 'Lead' }
    color { '#1F93FF' }
  end

  factory :deal do
    account
    funnel_stage { association(:funnel, account: account).stages.first }
    contact { association(:contact, account: account) }
    title { 'Enrollment' }
  end
end
