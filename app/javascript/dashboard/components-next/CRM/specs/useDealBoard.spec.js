import DealsAPI from 'dashboard/api/deals';
import { useDealBoard } from '../useDealBoard';

vi.mock('dashboard/api/deals', () => ({ default: { getByStage: vi.fn() } }));

const page = (ids, count) => ({
  data: { meta: { count }, payload: ids.map(id => ({ id })) },
});

describe('useDealBoard', () => {
  it('appends the next page without repeating deals', async () => {
    DealsAPI.getByStage
      .mockResolvedValueOnce(page([3, 2], 3))
      .mockResolvedValueOnce(page([2, 1], 3));
    const { columns, loadStage, loadStages } = useDealBoard();

    await loadStages([{ id: 7 }]);
    await loadStage(7, 2);

    expect(columns[7].deals.map(deal => deal.id)).toEqual([3, 2, 1]);
    expect(columns[7].count).toBe(3);
  });
});
