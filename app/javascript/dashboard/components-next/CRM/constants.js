export const STAGE_TYPES = ['open', 'won', 'lost'];
export const MAX_STAGES = 20;
export const DEFAULT_STAGE_COLOR = '#1F93FF';

// Admissions funnel offered to accounts that have none yet.
export const ADMISSION_STAGES = [
  { key: 'LEAD', color: '#64748B', stageType: 'open' },
  { key: 'CONTACTED', color: '#1F93FF', stageType: 'open' },
  { key: 'QUALIFIED', color: '#8B5CF6', stageType: 'open' },
  { key: 'APPLIED', color: '#F59E0B', stageType: 'open' },
  { key: 'DOCUMENTS', color: '#F97316', stageType: 'open' },
  { key: 'ENROLLED', color: '#22C55E', stageType: 'won' },
  { key: 'LOST', color: '#EF4444', stageType: 'lost' },
];
export const DEAL_CURRENCY = 'BRL';
