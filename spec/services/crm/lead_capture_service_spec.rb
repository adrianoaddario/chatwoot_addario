require 'rails_helper'

RSpec.describe Crm::LeadCaptureService do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:contact) { create(:contact, account: account, name: 'Maria') }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact) }
  let(:message) { create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming) }
  let!(:funnel) { create(:funnel, account: account, lead_inbox_ids: [inbox.id]) }

  def capture(incoming = message)
    described_class.new(message: incoming).perform
  end

  it 'opens a deal in the first stage when the contact writes' do
    capture

    expect(account.deals.sole).to have_attributes(title: 'Maria', contact: contact, funnel_stage: funnel.stages.first)
  end

  it 'does not open a second deal while one is in progress' do
    create(:deal, account: account, funnel_stage: funnel.stages.first, contact: contact)

    expect { capture }.not_to change(Deal, :count)
  end

  it 'ignores later messages of the same conversation' do
    message
    later = create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming)

    expect { capture(later) }.not_to change(Deal, :count)
  end

  it 'ignores outgoing messages' do
    outgoing = create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :outgoing)

    expect { capture(outgoing) }.not_to change(Deal, :count)
  end

  it 'ignores inboxes that do not feed a funnel' do
    funnel.update!(lead_inbox_ids: [])

    expect { capture }.not_to change(Deal, :count)
  end

  it 'refuses an inbox of another account' do
    funnel.lead_inbox_ids = [create(:inbox).id]

    expect(funnel).not_to be_valid
  end
end
