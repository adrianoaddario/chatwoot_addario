<script setup>
import { onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import Draggable from 'vuedraggable';
import FunnelsAPI from 'dashboard/api/funnels';
import { useAlert } from 'dashboard/composables';
import { useMapGetter, useStore } from 'dashboard/composables/store';
import Button from 'dashboard/components-next/button/Button.vue';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import { DEFAULT_STAGE_COLOR, MAX_STAGES, STAGE_TYPES } from './constants';

const emit = defineEmits(['saved']);
const { t } = useI18n();
const store = useStore();
const inboxes = useMapGetter('inboxes/getInboxes');

const dialogRef = ref(null);
const funnelId = ref(null);
const name = ref('');
const stages = ref([]);
const removedIds = ref([]);
const leadInboxIds = ref([]);
const isSaving = ref(false);
let nextKey = 0;

const buildStage = (stage = {}) => {
  nextKey += 1;
  return {
    key: nextKey,
    id: stage.id,
    name: stage.name || '',
    color: stage.color || DEFAULT_STAGE_COLOR,
    stageType: stage.stage_type || 'open',
  };
};

const open = funnel => {
  funnelId.value = funnel?.id || null;
  name.value = funnel?.name || '';
  stages.value = funnel ? funnel.stages.map(buildStage) : [buildStage()];
  removedIds.value = [];
  leadInboxIds.value = [...(funnel?.lead_inbox_ids || [])];
  dialogRef.value.open();
};

const addStage = () => stages.value.push(buildStage());

const removeStage = index => {
  const [removed] = stages.value.splice(index, 1);
  if (removed.id) removedIds.value.push(removed.id);
};

const save = async () => {
  const kept = stages.value.map((stage, position) => ({
    id: stage.id,
    name: stage.name.trim(),
    color: stage.color,
    stage_type: stage.stageType,
    position,
  }));
  const removed = removedIds.value.map(id => ({ id, _destroy: true }));
  const payload = {
    funnel: {
      name: name.value.trim(),
      // A blank entry keeps the key in the request when every inbox is unchecked.
      lead_inbox_ids: leadInboxIds.value.length ? leadInboxIds.value : [''],
      stages_attributes: [...kept, ...removed],
    },
  };

  isSaving.value = true;
  try {
    const { data } = funnelId.value
      ? await FunnelsAPI.update(funnelId.value, payload)
      : await FunnelsAPI.create(payload);
    dialogRef.value.close();
    emit('saved', data);
  } catch (error) {
    useAlert(error.response?.data?.message || t('CRM.ERROR'));
  } finally {
    isSaving.value = false;
  }
};

onMounted(() => store.dispatch('inboxes/get'));

defineExpose({ open });
</script>

<template>
  <Dialog
    ref="dialogRef"
    width="2xl"
    overflow-y-auto
    :title="funnelId ? t('CRM.FUNNEL.EDIT') : t('CRM.FUNNEL.NEW')"
    :confirm-button-label="t('CRM.SAVE')"
    :is-loading="isSaving"
    :disable-confirm-button="
      !name.trim() || !stages.length || stages.some(s => !s.name.trim())
    "
    @confirm="save"
  >
    <div class="flex flex-col gap-4">
      <Input v-model="name" :label="t('CRM.FUNNEL.NAME')" />
      <span class="text-sm font-medium text-n-slate-12">
        {{ t('CRM.FUNNEL.STAGES') }}
      </span>
      <Draggable
        v-model="stages"
        item-key="key"
        handle=".stage-handle"
        class="flex flex-col gap-2"
      >
        <template #item="{ element, index }">
          <div class="flex items-center gap-2">
            <span
              class="cursor-grab stage-handle i-lucide-grip-vertical size-4 text-n-slate-10 shrink-0"
            />
            <input
              v-model="element.color"
              type="color"
              class="!mb-0 size-8 p-0 cursor-pointer shrink-0"
              :aria-label="t('CRM.FUNNEL.STAGE_COLOR')"
            />
            <Input
              v-model="element.name"
              class="flex-1"
              :placeholder="t('CRM.FUNNEL.STAGE_NAME')"
            />
            <select
              v-model="element.stageType"
              class="!mb-0 !w-40 text-sm"
              :aria-label="t('CRM.FUNNEL.STAGE_TYPE')"
            >
              <option v-for="type in STAGE_TYPES" :key="type" :value="type">
                {{ t(`CRM.STAGE_TYPES.${type.toUpperCase()}`) }}
              </option>
            </select>
            <Button
              ghost
              ruby
              sm
              type="button"
              icon="i-lucide-trash-2"
              :aria-label="t('CRM.FUNNEL.REMOVE_STAGE')"
              :disabled="stages.length === 1"
              @click="removeStage(index)"
            />
          </div>
        </template>
      </Draggable>
      <Button
        faded
        slate
        sm
        type="button"
        icon="i-lucide-plus"
        :label="t('CRM.FUNNEL.ADD_STAGE')"
        :disabled="stages.length >= MAX_STAGES"
        @click="addStage"
      />
      <fieldset v-if="inboxes.length" class="flex flex-col gap-1">
        <legend class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.FUNNEL.LEAD_INBOXES') }}
        </legend>
        <p class="mb-1 text-xs text-n-slate-11">
          {{ t('CRM.FUNNEL.LEAD_INBOXES_HELP') }}
        </p>
        <label
          v-for="inbox in inboxes"
          :key="inbox.id"
          class="flex items-center gap-2 text-sm text-n-slate-12"
        >
          <input v-model="leadInboxIds" type="checkbox" :value="inbox.id" />
          {{ inbox.name }}
        </label>
      </fieldset>
    </div>
  </Dialog>
</template>
