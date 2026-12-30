import { reactive } from 'vue';
import DealsAPI from 'dashboard/api/deals';

export function useDealBoard() {
  const columns = reactive({});

  const loadStage = async (stageId, page = 1) => {
    const { data } = await DealsAPI.getByStage(stageId, page);
    const previous = page > 1 ? columns[stageId].deals : [];
    const knownIds = new Set(previous.map(deal => deal.id));
    columns[stageId] = {
      page,
      count: data.meta.count,
      deals: [
        ...previous,
        ...data.payload.filter(deal => !knownIds.has(deal.id)),
      ],
    };
  };

  const loadStages = stages => {
    stages.forEach(stage => {
      columns[stage.id] = { page: 1, count: 0, deals: [] };
    });
    return Promise.all(stages.map(stage => loadStage(stage.id)));
  };

  return { columns, loadStage, loadStages };
}
