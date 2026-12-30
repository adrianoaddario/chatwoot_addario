/* global axios */
import ApiClient from './ApiClient';

class DealsAPI extends ApiClient {
  constructor() {
    super('deals', { accountScoped: true });
  }

  getByContact(contactId) {
    return axios.get(this.url, { params: { contact_id: contactId } });
  }

  getByStage(stageId, page = 1) {
    return axios.get(this.url, {
      params: { funnel_stage_id: stageId, page },
    });
  }
}

export default new DealsAPI();
