class Funnel < ApplicationRecord
  MAX_STAGES = 20

  belongs_to :account
  has_many :stages, -> { order(:position) }, class_name: 'FunnelStage', inverse_of: :funnel, dependent: :destroy
  has_many :deals, through: :stages

  accepts_nested_attributes_for :stages, allow_destroy: true
  normalizes :lead_inbox_ids, with: ->(ids) { ids.compact.uniq }

  validates :name, presence: true, length: { maximum: 100 }, uniqueness: { scope: :account_id }
  validate :validate_stage_count
  validate :validate_removed_stages_are_empty
  validate :validate_lead_inboxes, if: :will_save_change_to_lead_inbox_ids?

  private

  def validate_lead_inboxes
    errors.add(:lead_inbox_ids, 'contains an unknown inbox') if account.inboxes.where(id: lead_inbox_ids).count != lead_inbox_ids.uniq.size

    taken_ids = account.funnels.where.not(id: id).pluck(:lead_inbox_ids).flatten
    errors.add(:lead_inbox_ids, 'already feed another funnel') if lead_inbox_ids.intersect?(taken_ids)
  end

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
