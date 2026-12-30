require 'rails_helper'

RSpec.describe 'Funnels API', type: :request do
  let(:account) { create(:account) }
  let(:admin) { create(:user, account: account, role: :administrator) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:url) { "/api/v1/accounts/#{account.id}/funnels" }
  let(:params) do
    { funnel: { name: 'Admissions', stages_attributes: [
      { name: 'Lead', color: '#1F93FF', position: 0 },
      { name: 'Enrolled', color: '#22C55E', position: 1, stage_type: 'won' }
    ] } }
  end

  it 'requires authentication' do
    get url

    expect(response).to have_http_status(:unauthorized)
  end

  it 'lets an administrator create a funnel with ordered stages' do
    post url, params: params, headers: admin.create_new_auth_token, as: :json

    expect(response).to have_http_status(:success)
    expect(response.parsed_body['stages'].pluck('name', 'stage_type')).to eq([%w[Lead open], %w[Enrolled won]])
  end

  it 'does not let an agent create a funnel' do
    post url, params: params, headers: agent.create_new_auth_token, as: :json

    expect(response).to have_http_status(:unauthorized)
  end

  it 'lists only the funnels of the account' do
    funnel = create(:funnel, account: account)
    create(:funnel)

    get url, headers: agent.create_new_auth_token, as: :json

    expect(response.parsed_body['payload'].pluck('id')).to eq([funnel.id])
  end

  it 'rejects an invalid stage color' do
    params[:funnel][:stages_attributes][0][:color] = 'blue'

    post url, params: params, headers: admin.create_new_auth_token, as: :json

    expect(response).to have_http_status(:unprocessable_entity)
  end

  it 'keeps a stage that still has deals' do
    deal = create(:deal, account: account)
    funnel = deal.funnel_stage.funnel

    patch "#{url}/#{funnel.id}",
          params: { funnel: { stages_attributes: [{ id: deal.funnel_stage_id, _destroy: true }, { name: 'New', color: '#1F93FF' }] } },
          headers: admin.create_new_auth_token, as: :json

    expect(response).to have_http_status(:unprocessable_entity)
    expect(deal.reload.funnel_stage).to be_present
  end

  it 'does not delete a funnel that has deals' do
    funnel = create(:deal, account: account).funnel_stage.funnel

    delete "#{url}/#{funnel.id}", headers: admin.create_new_auth_token, as: :json

    expect(response).to have_http_status(:unprocessable_entity)
  end

  it 'deletes an empty funnel' do
    funnel = create(:funnel, account: account)

    delete "#{url}/#{funnel.id}", headers: admin.create_new_auth_token, as: :json

    expect(response).to have_http_status(:success)
    expect(account.funnels).to be_empty
  end

  it 'turns off lead capture when no inbox is selected' do
    funnel = create(:funnel, account: account, lead_inbox_ids: [create(:inbox, account: account).id])

    patch "#{url}/#{funnel.id}", params: { funnel: { lead_inbox_ids: [''] } }, headers: admin.create_new_auth_token, as: :json

    expect(funnel.reload.lead_inbox_ids).to eq([])
  end
end
