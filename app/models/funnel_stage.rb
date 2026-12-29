class FunnelStage < ApplicationRecord
  belongs_to :funnel, inverse_of: :stages
  has_many :deals, dependent: :delete_all

  enum :stage_type, { open: 0, won: 1, lost: 2 }, validate: true

  validates :name, presence: true, length: { maximum: 100 }
  validates :color, format: { with: /\A#\h{6}\z/ }
  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
end
