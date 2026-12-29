class Deal < ApplicationRecord
  belongs_to :account
  belongs_to :funnel_stage
  belongs_to :contact
  belongs_to :assignee, class_name: 'User', optional: true

  validates :title, presence: true, length: { maximum: 200 }
  validates :value, numericality: { greater_than_or_equal_to: 0, less_than: 10**10 }, allow_nil: true
  validate :validate_stage_account
  validate :validate_contact_account
  validate :validate_assignee_membership

  private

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
