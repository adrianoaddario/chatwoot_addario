class LeadCaptureListener < BaseListener
  def message_created(event)
    message = extract_message_and_account(event)[0]
    Crm::LeadCaptureService.new(message: message).perform
  end
end
