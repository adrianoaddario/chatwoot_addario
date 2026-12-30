# Opens a deal in the funnel that captures leads from the inbox when a contact starts a conversation.
class Crm::LeadCaptureService
  pattr_initialize [:message!]

  def perform
    return unless message.incoming? && funnel && first_incoming_message?
    return if contact.blocked? || open_deal?

    create_deal
  end

  private

  def funnel
    @funnel ||= message.account.funnels.includes(:stages).find { |item| item.lead_inbox_ids.include?(message.inbox_id) }
  end

  def contact
    message.conversation.contact
  end

  def first_incoming_message?
    !message.conversation.messages.incoming.exists?(id: ...message.id)
  end

  def open_deal?
    message.account.deals.exists?(contact: contact, funnel_stage: funnel.stages.select(&:open?))
  end

  def create_deal
    stage = funnel.stages.find(&:open?)
    return unless stage

    title = contact.name.presence || contact.phone_number.presence || contact.email.presence || "##{message.conversation.display_id}"
    message.account.deals.create!(
      contact: contact, funnel_stage: stage, title: title.truncate(200), assignee: message.conversation.assignee
    )
  end
end
