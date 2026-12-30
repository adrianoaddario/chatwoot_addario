module AccountCrm
  extend ActiveSupport::Concern

  included do
    has_many :companies, dependent: :destroy_async
    has_many :deals, dependent: :destroy_async
    has_many :funnels, dependent: :destroy_async
  end
end
