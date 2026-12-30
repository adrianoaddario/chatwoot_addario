<script setup>
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { debounce } from '@chatwoot/utils';
import ContactsAPI from 'dashboard/api/contacts';
import DealsAPI from 'dashboard/api/deals';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useMapGetter, useStore } from 'dashboard/composables/store';
import Button from 'dashboard/components-next/button/Button.vue';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Input from 'dashboard/components-next/input/Input.vue';

const props = defineProps({
  funnels: { type: Array, required: true },
});

const emit = defineEmits(['saved']);

const SEARCH_DELAY = 300;
const MIN_SEARCH_LENGTH = 2;

const { t } = useI18n();
const { isAdmin } = useAdmin();
const store = useStore();
const agents = useMapGetter('agents/getAgents');

const dialogRef = ref(null);
const form = ref({});
const contact = ref(null);
const search = ref('');
const results = ref([]);
const isSaving = ref(false);
const history = ref([]);

const stages = computed(
  () =>
    props.funnels.find(funnel => funnel.id === form.value.funnelId)?.stages ||
    []
);

const selectFunnel = funnelId => {
  form.value.funnelId = funnelId;
  form.value.stageId = stages.value[0]?.id;
};

const loadHistory = async dealId => {
  try {
    const { data } = await DealsAPI.show(dealId);
    if (dealId === form.value.id) history.value = data.stage_changes;
  } catch (error) {
    useAlert(t('CRM.ERROR'));
  }
};

const formatDate = timestamp => new Date(timestamp * 1000).toLocaleString();

const isValid = computed(
  () => Boolean(form.value.title?.trim()) && Boolean(contact.value)
);

const open = ({ deal, stageId, funnelId, contact: initialContact }) => {
  store.dispatch('agents/get');
  form.value = {
    id: deal?.id,
    title: deal?.title || '',
    value: deal?.value ?? '',
    funnelId: deal?.funnel_id || funnelId || props.funnels[0]?.id,
    stageId: deal?.funnel_stage_id || stageId,
    previousStageId: deal?.funnel_stage_id,
    assigneeId: deal?.assignee_id || null,
  };
  form.value.stageId ||= stages.value[0]?.id;
  contact.value = deal?.contact || initialContact || null;
  history.value = [];
  if (deal) loadHistory(deal.id);
  search.value = '';
  results.value = [];
  dialogRef.value.open();
};

const searchContacts = debounce(
  async query => {
    if (query.trim().length < MIN_SEARCH_LENGTH) {
      results.value = [];
      return;
    }
    const { data } = await ContactsAPI.search(query.trim());
    if (query === search.value) results.value = data.payload;
  },
  SEARCH_DELAY,
  false
);

const selectContact = selected => {
  contact.value = selected;
  results.value = [];
  search.value = '';
};

const submit = async request => {
  isSaving.value = true;
  try {
    await request();
    dialogRef.value.close();
    emit('saved', [form.value.stageId, form.value.previousStageId]);
  } catch (error) {
    useAlert(error.response?.data?.message || t('CRM.ERROR'));
  } finally {
    isSaving.value = false;
  }
};

const save = () => {
  if (!isValid.value) return;

  const payload = {
    deal: {
      title: form.value.title.trim(),
      value: form.value.value === '' ? null : form.value.value,
      funnel_stage_id: form.value.stageId,
      contact_id: contact.value.id,
      assignee_id: form.value.assigneeId,
    },
  };
  submit(() =>
    form.value.id
      ? DealsAPI.update(form.value.id, payload)
      : DealsAPI.create(payload)
  );
};

const remove = () => submit(() => DealsAPI.delete(form.value.id));

defineExpose({ open });
</script>

<template>
  <Dialog
    ref="dialogRef"
    :title="form.id ? t('CRM.DEAL.EDIT') : t('CRM.DEAL.NEW')"
    :confirm-button-label="t('CRM.SAVE')"
    :is-loading="isSaving"
    :disable-confirm-button="!isValid"
    @confirm="save"
  >
    <div class="flex flex-col gap-4">
      <Input
        v-model="form.title"
        :label="t('CRM.DEAL.TITLE')"
        :placeholder="t('CRM.DEAL.TITLE_PLACEHOLDER')"
      />
      <div v-if="contact" class="flex items-center justify-between gap-2">
        <span class="text-sm truncate text-n-slate-12">{{ contact.name }}</span>
        <Button
          link
          sm
          type="button"
          :label="t('CRM.DEAL.CHANGE_CONTACT')"
          @click="contact = null"
        />
      </div>
      <div v-else class="flex flex-col gap-1">
        <Input
          v-model="search"
          :label="t('CRM.DEAL.CONTACT')"
          :placeholder="t('CRM.DEAL.SEARCH_CONTACT')"
          @input="searchContacts(search)"
        />
        <div class="flex flex-col overflow-y-auto max-h-40">
          <Button
            v-for="result in results"
            :key="result.id"
            ghost
            slate
            sm
            type="button"
            justify="start"
            :label="
              [result.name, result.phone_number || result.email]
                .filter(Boolean)
                .join(' · ')
            "
            @click="selectContact(result)"
          />
        </div>
      </div>
      <Input
        v-model="form.value"
        type="number"
        min="0"
        :label="t('CRM.DEAL.VALUE')"
      />
      <label v-if="funnels.length > 1" class="text-sm text-n-slate-12">
        {{ t('CRM.FUNNEL.NAME') }}
        <select
          :value="form.funnelId"
          class="!mb-0"
          @change="selectFunnel(Number($event.target.value))"
        >
          <option v-for="item in funnels" :key="item.id" :value="item.id">
            {{ item.name }}
          </option>
        </select>
      </label>
      <label class="text-sm text-n-slate-12">
        {{ t('CRM.DEAL.STAGE') }}
        <select v-model="form.stageId" class="!mb-0">
          <option v-for="stage in stages" :key="stage.id" :value="stage.id">
            {{ stage.name }}
          </option>
        </select>
      </label>
      <label class="text-sm text-n-slate-12">
        {{ t('CRM.DEAL.ASSIGNEE') }}
        <select v-model="form.assigneeId" class="!mb-0">
          <option :value="null">{{ t('CRM.DEAL.UNASSIGNED') }}</option>
          <option v-for="agent in agents" :key="agent.id" :value="agent.id">
            {{ agent.available_name || agent.name }}
          </option>
        </select>
      </label>
      <div v-if="history.length" class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.DEAL.HISTORY') }}
        </span>
        <ul class="m-0 overflow-y-auto list-none max-h-32">
          <li
            v-for="change in history"
            :key="change.id"
            class="text-xs text-n-slate-11"
          >
            {{
              [
                formatDate(change.created_at),
                [change.from_stage_name, change.to_stage_name]
                  .filter(Boolean)
                  .join(' → '),
                change.user_name || t('CRM.DEAL.AUTOMATIC'),
              ].join(' · ')
            }}
          </li>
        </ul>
      </div>
      <Button
        v-if="form.id && isAdmin"
        link
        ruby
        sm
        type="button"
        :label="t('CRM.DEAL.DELETE')"
        @click="remove"
      />
    </div>
  </Dialog>
</template>
