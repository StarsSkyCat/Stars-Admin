<script setup lang="ts">
import type { ActionItem, TableActionProps } from '@vben/common-ui';

import { computed } from 'vue';

import { VbenTableAction } from '@vben/common-ui';

const props = withDefaults(
  defineProps<{
    actions?: ActionItem[];
    align?: TableActionProps['align'];
    dropdownActions?: ActionItem[];
  }>(),
  { actions: () => [], align: 'start', dropdownActions: () => [] },
);

const buttons = computed<ActionItem[]>(() =>
  props.actions.map((action, index) => ({
    size: 'sm',
    variant: index === 0 ? 'outline' : 'ghost',
    ...action,
  })),
);
</script>

<template>
  <VbenTableAction
    :actions="buttons"
    :align="align"
    :dropdown-actions="dropdownActions"
    class="[&>button[aria-haspopup=menu]]:h-8 [&>button[aria-haspopup=menu]]:text-xs [&>button[aria-haspopup=menu]]:text-muted-foreground [&>button[aria-haspopup=menu]:hover]:bg-accent [&>button[aria-haspopup=menu]:hover]:no-underline"
    more-text="更多"
  />
</template>
