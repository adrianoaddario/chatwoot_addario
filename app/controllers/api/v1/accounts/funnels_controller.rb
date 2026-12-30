class Api::V1::Accounts::FunnelsController < Api::V1::Accounts::BaseController
  before_action :check_authorization
  before_action :fetch_funnel, only: [:update, :destroy]

  def index
    @funnels = Current.account.funnels.includes(:stages).order(:name)
  end

  def create
    @funnel = Current.account.funnels.create!(funnel_params)
  end

  def update
    @funnel.update!(funnel_params)
    @funnel.stages.reload
  end

  def destroy
    return render_could_not_create_error('Delete the deals before deleting the funnel') if @funnel.deals.exists?

    @funnel.destroy!
    head :ok
  end

  private

  def fetch_funnel
    @funnel = Current.account.funnels.find(params[:id])
  end

  def funnel_params
    params.require(:funnel).permit(:name, lead_inbox_ids: [], stages_attributes: [:id, :name, :color, :stage_type, :position, :_destroy])
  end
end
