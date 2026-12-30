<script setup>
import { ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import DealsAPI from 'dashboard/api/deals';
import FunnelsAPI from 'dashboard/api/funnels';
import { useAlert } from 'dashboard/composables';
import Button from 'dashboard/components-next/button/Button.vue';
import DealDialog from './DealDialog.vue';

const props = defineProps({
  contact: { type: Object, required: true },
});

const { t } = useI18n();

const funnels = ref([]);
const deals = ref([]);
const dialogRef = ref(null);

const load = async () => {
  const contactId = props.contact.id;
  if (!contactId) return;

  try {
    const [funnelResponse, dealResponse] = await Promise.all([
      FunnelsAPI.get(),
      DealsAPI.getByContact(contactId),
    ]);
    if (contactId !== props.contact.id) return;

    funnels.value = funnelResponse.data.payload;
    deals.value = dealResponse.data.payload;
  } catch (error) {
    useAlert(t('CRM.ERROR'));
  }
};

watch(
  () => props.contact.id,
  () => {
    funnels.value = [];
    deals.value = [];
    load();
  },
  { immediate: true }
);
</script>

<template>
  <div class="flex flex-col gap-2 px-4 py-2">
    <Button
      v-for="deal in deals"
      :key="deal.id"
      ghost
      slate
      sm
      justify="start"
      :label="`${deal.title} · ${deal.stage_name}`"
      @click="dialogRef.open({ deal })"
    />
    <p v-if="!deals.length" class="mb-0 text-sm text-n-slate-11">
      {{ t('CRM.DEAL.NONE') }}
    </p>
    <Button
      v-if="funnels.length"
      faded
      slate
      sm
      icon="i-lucide-plus"
      :label="t('CRM.DEAL.NEW')"
      @click="dialogRef.open({ contact })"
    />
    <DealDialog ref="dialogRef" :funnels="funnels" @saved="load" />
  </div>
</template>
