class Api::V1::Accounts::DealsController < Api::V1::Accounts::BaseController
  RESULTS_PER_PAGE = 25

  before_action :check_authorization
  before_action :fetch_deal, only: [:update, :destroy]

  def index
    stage = FunnelStage.joins(:funnel).where(funnels: { account_id: Current.account.id }).find(params.require(:funnel_stage_id))
    deals = Current.account.deals.where(funnel_stage: stage)
    @deals_count = deals.count
    @deals = deals.includes(:contact, :assignee).order(updated_at: :desc, id: :desc)
                  .page(params[:page] || 1).per(RESULTS_PER_PAGE)
  end

  def create
    @deal = Current.account.deals.create!(deal_params)
  end

  def update
    @deal.update!(deal_params)
  end

  def destroy
    @deal.destroy!
    head :ok
  end

  private

  def fetch_deal
    @deal = Current.account.deals.find(params[:id])
  end

  def deal_params
    params.require(:deal).permit(:title, :value, :funnel_stage_id, :contact_id, :assignee_id)
  end
end
