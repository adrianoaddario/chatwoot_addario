/* global axios */
import ApiClient from './ApiClient';

class DealsAPI extends ApiClient {
  constructor() {
    super('deals', { accountScoped: true });
  }

  getByStage(stageId, page = 1) {
    return axios.get(this.url, {
      params: { funnel_stage_id: stageId, page },
    });
  }
}

export default new DealsAPI();
