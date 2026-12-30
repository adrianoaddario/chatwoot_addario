<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import Draggable from 'vuedraggable';
import DealsAPI from 'dashboard/api/deals';
import FunnelsAPI from 'dashboard/api/funnels';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import Button from 'dashboard/components-next/button/Button.vue';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import DealDialog from 'dashboard/components-next/CRM/DealDialog.vue';
import FunnelDialog from 'dashboard/components-next/CRM/FunnelDialog.vue';
import {
  ADMISSION_STAGES,
  DEAL_CURRENCY,
} from 'dashboard/components-next/CRM/constants';
import { useDealBoard } from 'dashboard/components-next/CRM/useDealBoard';

const { t, n } = useI18n();
const { isAdmin } = useAdmin();
const { columns, loadStage, loadStages } = useDealBoard();

const funnels = ref([]);
const funnelId = ref(null);
const isLoading = ref(true);
const funnelDialog = ref(null);
const dealDialog = ref(null);
const deleteDialog = ref(null);

const funnel = computed(() =>
  funnels.value.find(item => item.id === funnelId.value)
);

const showError = error =>
  useAlert(error.response?.data?.error || t('CRM.ERROR'));

const selectFunnel = async id => {
  funnelId.value = id;
  if (funnel.value) await loadStages(funnel.value.stages);
};

const fetchFunnels = async preferredId => {
  try {
    const { data } = await FunnelsAPI.get();
    funnels.value = data.payload;
    const preferred = funnels.value.find(item => item.id === preferredId);
    await selectFunnel((preferred || funnels.value[0])?.id);
  } catch (error) {
    showError(error);
  } finally {
    isLoading.value = false;
  }
};

const createAdmissionFunnel = async () => {
  try {
    const { data } = await FunnelsAPI.create({
      funnel: {
        name: t('CRM.ADMISSION.NAME'),
        stages_attributes: ADMISSION_STAGES.map((stage, position) => ({
          name: t(`CRM.ADMISSION.STAGES.${stage.key}`),
          color: stage.color,
          stage_type: stage.stageType,
          position,
        })),
      },
    });
    await fetchFunnels(data.id);
  } catch (error) {
    showError(error);
  }
};

const deleteFunnel = async () => {
  deleteDialog.value.close();
  try {
    await FunnelsAPI.delete(funnelId.value);
    await fetchFunnels();
  } catch (error) {
    showError(error);
  }
};

const reloadStages = stageIds =>
  Promise.all(
    [...new Set(stageIds)].filter(id => columns[id]).map(id => loadStage(id))
  ).catch(showError);

const moveDeal = async (stage, event) => {
  const change = event.added || event.moved;
  if (!change) return;

  const deal = change.element;
  const previousStageId = deal.funnel_stage_id;
  if (event.added) {
    columns[stage.id].count += 1;
    columns[previousStageId].count -= 1;
    deal.funnel_stage_id = stage.id;
  }
  try {
    await DealsAPI.update(deal.id, {
      deal: {
        funnel_stage_id: stage.id,
        after_deal_id: columns[stage.id].deals[change.newIndex - 1]?.id || null,
      },
    });
  } catch (error) {
    showError(error);
    await reloadStages([stage.id, previousStageId]);
  }
};

onMounted(() => fetchFunnels());
</script>

<template>
  <section class="flex flex-col w-full h-full overflow-hidden bg-n-surface-1">
    <header class="flex flex-wrap items-center justify-between gap-3 px-6 py-4">
      <div class="flex items-center gap-3">
        <h1 class="text-heading-1 text-n-slate-12">{{ t('CRM.HEADER') }}</h1>
        <select
          v-if="funnels.length"
          :value="funnelId"
          class="!mb-0 !w-64 text-sm"
          :aria-label="t('CRM.FUNNEL.NAME')"
          @change="selectFunnel(Number($event.target.value))"
        >
          <option v-for="item in funnels" :key="item.id" :value="item.id">
            {{ item.name }}
          </option>
        </select>
      </div>
      <div class="flex items-center gap-2">
        <template v-if="isAdmin">
          <Button
            v-if="funnel"
            ghost
            ruby
            sm
            icon="i-lucide-trash-2"
            :aria-label="t('CRM.FUNNEL.DELETE')"
            @click="deleteDialog.open()"
          />
          <Button
            v-if="funnel"
            faded
            slate
            sm
            :label="t('CRM.FUNNEL.EDIT')"
            @click="funnelDialog.open(funnel)"
          />
          <Button
            faded
            slate
            sm
            icon="i-lucide-plus"
            :label="t('CRM.FUNNEL.NEW')"
            @click="funnelDialog.open()"
          />
        </template>
        <Button
          v-if="funnel"
          sm
          icon="i-lucide-plus"
          :label="t('CRM.DEAL.NEW')"
          @click="dealDialog.open({ funnelId: funnel.id })"
        />
      </div>
    </header>

    <div v-if="isLoading" class="flex justify-center py-10">
      <Spinner />
    </div>
    <div v-else-if="!funnel" class="flex flex-col items-center gap-4 py-16">
      <p class="text-sm text-n-slate-11">{{ t('CRM.EMPTY') }}</p>
      <Button
        v-if="isAdmin"
        :label="t('CRM.ADMISSION.CREATE')"
        @click="createAdmissionFunnel"
      />
    </div>
    <div v-else class="flex flex-1 min-h-0 gap-3 px-6 pb-4 overflow-x-auto">
      <div
        v-for="stage in funnel.stages"
        :key="stage.id"
        class="flex flex-col w-72 gap-2 p-2 shrink-0 rounded-xl bg-n-alpha-2"
      >
        <div class="flex items-center gap-2 px-1">
          <svg class="size-3 shrink-0" viewBox="0 0 12 12" aria-hidden="true">
            <circle cx="6" cy="6" r="6" :fill="stage.color" />
          </svg>
          <span class="text-sm font-medium truncate text-n-slate-12">
            {{ stage.name }}
          </span>
          <span class="text-xs ms-auto text-n-slate-11">
            {{ n(columns[stage.id]?.count || 0) }}
          </span>
        </div>
        <Draggable
          v-if="columns[stage.id]"
          :list="columns[stage.id].deals"
          group="deals"
          item-key="id"
          class="flex flex-col flex-1 gap-2 overflow-y-auto min-h-16"
          @change="moveDeal(stage, $event)"
        >
          <template #item="{ element }">
            <button
              type="button"
              class="flex flex-col items-start w-full gap-1 p-3 rounded-lg shrink-0 text-start cursor-grab bg-n-solid-2 outline outline-1 outline-n-weak"
              @click="dealDialog.open({ deal: element })"
            >
              <span class="text-sm font-medium text-n-slate-12">
                {{ element.title }}
              </span>
              <span class="text-xs text-n-slate-11">
                {{ element.contact.name }}
              </span>
              <span
                v-if="element.value !== null"
                class="text-xs text-n-slate-11"
              >
                {{
                  n(element.value, {
                    style: 'currency',
                    currency: DEAL_CURRENCY,
                  })
                }}
              </span>
              <span
                v-if="element.assignee_name"
                class="text-xs text-n-slate-10"
              >
                {{ element.assignee_name }}
              </span>
            </button>
          </template>
        </Draggable>
        <Button
          v-if="columns[stage.id]?.deals.length < columns[stage.id]?.count"
          link
          sm
          :label="t('CRM.LOAD_MORE')"
          @click="loadStage(stage.id, columns[stage.id].page + 1)"
        />
      </div>
    </div>

    <Dialog
      ref="deleteDialog"
      type="alert"
      :title="t('CRM.FUNNEL.DELETE')"
      :description="t('CRM.FUNNEL.DELETE_CONFIRM')"
      @confirm="deleteFunnel"
    />
    <FunnelDialog ref="funnelDialog" @saved="fetchFunnels($event.id)" />
    <DealDialog
      v-if="funnel"
      ref="dealDialog"
      :funnels="funnels"
      @saved="reloadStages"
    />
  </section>
</template>
