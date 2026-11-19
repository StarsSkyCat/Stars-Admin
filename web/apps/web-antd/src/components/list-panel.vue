<script setup lang="ts">
import { Card } from 'ant-design-vue';
</script>

<template>
  <Card :body-style="{ padding: 0 }" class="min-w-0">
    <div
      v-if="$slots.filters"
      class="border-b border-border px-4 pt-4 pb-2 sm:px-6"
    >
      <slot name="filters"></slot>
    </div>
    <div
      class="flex flex-wrap items-center justify-between gap-3 px-4 py-4 sm:px-6"
    >
      <p aria-live="polite" class="m-0 text-sm text-muted-foreground">
        <slot name="summary"></slot>
      </p>
      <slot name="toolbar"></slot>
    </div>
    <slot></slot>
    <div v-if="$slots.footer" class="border-t border-border px-4 py-4 sm:px-6">
      <slot name="footer"></slot>
    </div>
  </Card>
</template>
