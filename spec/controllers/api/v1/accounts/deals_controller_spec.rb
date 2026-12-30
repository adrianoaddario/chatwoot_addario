require 'rails_helper'

RSpec.describe 'Deals API', type: :request do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:url) { "/api/v1/accounts/#{account.id}/deals" }
  let(:funnel) { create(:funnel, account: account) }
  let(:stage) { funnel.stages.first }
  let(:contact) { create(:contact, account: account) }
  let(:deal) { create(:deal, account: account, funnel_stage: stage, contact: contact) }

  it 'lists the deals of a stage with the total count' do
    deal

    get url, params: { funnel_stage_id: stage.id }, headers: agent.create_new_auth_token

    expect(response.parsed_body['meta']['count']).to eq(1)
    expect(response.parsed_body['payload'].first['contact']['id']).to eq(contact.id)
  end

  it 'hides stages of other accounts' do
    other_stage = create(:funnel).stages.first

    get url, params: { funnel_stage_id: other_stage.id }, headers: agent.create_new_auth_token

    expect(response).to have_http_status(:not_found)
  end

  it 'lets an agent create a deal' do
    post url, params: { deal: { title: 'Nursing', value: 350, contact_id: contact.id, funnel_stage_id: stage.id } },
              headers: agent.create_new_auth_token, as: :json

    expect(response).to have_http_status(:success)
    expect(account.deals.sole.value).to eq(350)
  end

  it 'rejects a contact of another account' do
    post url, params: { deal: { title: 'Nursing', contact_id: create(:contact).id, funnel_stage_id: stage.id } },
              headers: agent.create_new_auth_token, as: :json

    expect(response).to have_http_status(:unprocessable_entity)
  end

  it 'moves a deal to another stage' do
    next_stage = create(:funnel_stage, funnel: funnel, position: 1)

    patch "#{url}/#{deal.id}", params: { deal: { funnel_stage_id: next_stage.id } }, headers: agent.create_new_auth_token, as: :json

    expect(deal.reload.funnel_stage).to eq(next_stage)
  end

  it 'does not move a deal to a stage of another account' do
    patch "#{url}/#{deal.id}", params: { deal: { funnel_stage_id: create(:funnel).stages.first.id } },
                               headers: agent.create_new_auth_token, as: :json

    expect(response).to have_http_status(:unprocessable_entity)
  end

  it 'does not let an agent delete a deal' do
    delete "#{url}/#{deal.id}", headers: agent.create_new_auth_token, as: :json

    expect(response).to have_http_status(:unauthorized)
  end

  it 'keeps the deals when contacts are merged' do
    base_contact = create(:contact, account: account)
    deal

    ContactMergeAction.new(account: account, base_contact: base_contact, mergee_contact: contact).perform

    expect(deal.reload.contact).to eq(base_contact)
  end

  it 'records who moved the deal between stages' do
    next_stage = create(:funnel_stage, funnel: funnel, name: 'Contacted', position: 1)

    patch "#{url}/#{deal.id}", params: { deal: { funnel_stage_id: next_stage.id } }, headers: agent.create_new_auth_token, as: :json
    get "#{url}/#{deal.id}", headers: agent.create_new_auth_token, as: :json

    expect(response.parsed_body['stage_changes'].pluck('from_stage_name', 'to_stage_name', 'user_name'))
      .to eq([[nil, 'Lead', nil], ['Lead', 'Contacted', agent.available_name]])
  end

  it 'places a dropped card below the given deal' do
    lower = create(:deal, account: account, funnel_stage: stage)
    upper = create(:deal, account: account, funnel_stage: stage)

    patch "#{url}/#{deal.id}", params: { deal: { after_deal_id: upper.id } }, headers: agent.create_new_auth_token, as: :json

    expect(Deal.where(funnel_stage: stage).ordered).to eq([upper, deal, lower])
  end

  it 'lists the deals of a contact' do
    deal
    create(:deal, account: account, funnel_stage: stage)

    get url, params: { contact_id: contact.id }, headers: agent.create_new_auth_token

    expect(response.parsed_body['payload'].pluck('id')).to eq([deal.id])
  end
end
