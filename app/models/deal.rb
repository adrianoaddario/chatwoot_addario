class Deal < ApplicationRecord
  belongs_to :account
  belongs_to :funnel_stage
  belongs_to :contact
  belongs_to :assignee, class_name: 'User', optional: true
  has_many :stage_changes, -> { order(:created_at, :id) }, class_name: 'DealStageChange', inverse_of: :deal, dependent: :delete_all

  validates :title, presence: true, length: { maximum: 200 }
  validates :value, numericality: { greater_than_or_equal_to: 0, less_than: 10**10 }, allow_nil: true
  validate :validate_stage_account
  validate :validate_contact_account
  validate :validate_assignee_membership

  before_save :apply_position
  after_save :record_stage_change, if: :saved_change_to_funnel_stage_id?

  scope :ordered, -> { order(:position, id: :desc) }

  # Where the card was dropped: the id of the deal right above it, or blank for the top of the column.
  def after_deal_id=(deal_id)
    @placement_requested = true
    @after_deal_id = deal_id
  end

  private

  def apply_position
    if @placement_requested
      self.position = position_after(@after_deal_id)
    elsif new_record? || will_save_change_to_funnel_stage_id?
      self.position = top_position
    end
    @placement_requested = false
  end

  def siblings
    self.class.where(funnel_stage_id: funnel_stage_id).where.not(id: id)
  end

  def top_position
    (siblings.minimum(:position) || 1) - 1
  end

  def position_after(deal_id)
    return top_position if deal_id.blank?

    above = siblings.find(deal_id).position
    below = siblings.where(position: above.next_float..).minimum(:position)
    below ? (above + below) / 2 : above + 1
  end

  def record_stage_change
    previous_stage_id = funnel_stage_id_before_last_save
    stage_changes.create!(
      user: Current.user,
      from_stage_id: previous_stage_id,
      from_stage_name: previous_stage_id && FunnelStage.find(previous_stage_id).name,
      to_stage_id: funnel_stage_id,
      to_stage_name: funnel_stage.name
    )
  end

  def validate_stage_account
    errors.add(:funnel_stage, 'is invalid') if funnel_stage && funnel_stage.funnel.account_id != account_id
  end

  def validate_contact_account
    errors.add(:contact, 'is invalid') if contact && contact.account_id != account_id
  end

  def validate_assignee_membership
    return unless assignee_id_changed? && assignee

    errors.add(:assignee, 'is invalid') unless assignee.account_users.exists?(account_id: account_id)
  end
end
