class Funnel < ApplicationRecord
  MAX_STAGES = 20

  belongs_to :account
  has_many :stages, -> { order(:position) }, class_name: 'FunnelStage', inverse_of: :funnel, dependent: :destroy
  has_many :deals, through: :stages

  accepts_nested_attributes_for :stages, allow_destroy: true

  validates :name, presence: true, length: { maximum: 100 }, uniqueness: { scope: :account_id }
  validate :validate_stage_count
  validate :validate_removed_stages_are_empty

  private

  def validate_stage_count
    count = stages.to_a.count { |stage| !stage.marked_for_destruction? }
    errors.add(:stages, "must have between 1 and #{MAX_STAGES} items") unless count.between?(1, MAX_STAGES)
  end

  def validate_removed_stages_are_empty
    removed_ids = stages.select(&:marked_for_destruction?).map(&:id)
    return unless Deal.exists?(funnel_stage_id: removed_ids)

    errors.add(:base, 'Move or delete the deals before removing their stage')
  end
end
