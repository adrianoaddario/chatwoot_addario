class DealStageChange < ApplicationRecord
  belongs_to :deal
  belongs_to :user, optional: true

  validates :to_stage_id, :to_stage_name, presence: true
end
