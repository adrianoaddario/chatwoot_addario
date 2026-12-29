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
end
