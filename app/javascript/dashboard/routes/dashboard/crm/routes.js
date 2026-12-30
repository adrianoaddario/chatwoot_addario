import { frontendURL } from '../../../helper/URLHelper';
import CrmBoard from './CrmBoard.vue';

export const routes = [
  {
    path: frontendURL('accounts/:accountId/crm'),
    name: 'crm_board',
    component: CrmBoard,
    meta: { permissions: ['administrator', 'agent'] },
  },
];
