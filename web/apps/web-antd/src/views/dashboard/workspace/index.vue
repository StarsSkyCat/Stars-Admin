<script setup lang="ts">
import { computed } from 'vue';
import { RouterLink, useRouter } from 'vue-router';

import { Page, VbenButton, WorkbenchHeader } from '@vben/common-ui';
import {
  BookOpenText,
  ChevronRight,
  Inbox,
  InspectionPanel,
  List,
  LockKeyhole,
  Menu,
  PanelLeft,
  RotateCw,
  Settings,
  SquareCode,
  UserRoundPen,
} from '@vben/icons';
import { useAccessStore, useUserStore } from '@vben/stores';

import { Card } from 'ant-design-vue';

import {
  generationPage,
  jobPages,
  systemPages,
} from '#/router/routes/modules/system';
import { useAuthStore } from '#/store';

const user = useUserStore();
const auth = useAuthStore();
const access = useAccessStore();
const router = useRouter();
const groups = [
  {
    pages: [
      [systemPages.users, UserRoundPen],
      [systemPages.roles, LockKeyhole],
      [systemPages.departments, PanelLeft],
      [systemPages.posts, InspectionPanel],
    ],
    title: '账号与组织',
  },
  {
    pages: [
      [systemPages.menus, Menu],
      [systemPages.dictionaries, BookOpenText],
      [systemPages.configs, Settings],
      [systemPages.files, Inbox],
    ],
    title: '系统配置与资源',
  },
  {
    pages: [
      [systemPages.audit, InspectionPanel],
      [jobPages.tasks, RotateCw],
      [jobPages.logs, List],
      [generationPage, SquareCode],
    ],
    title: '运维与开发',
  },
] as const;

const shortcuts = computed(() =>
  groups.flatMap(({ pages, title }) => {
    const items = pages.flatMap(([page, icon]) => {
      if (!router.hasRoute(page.name)) return [];
      const path = router.resolve({ name: page.name }).path;
      const menu = access.getMenuByPath(path);
      if (!menu || menu.show === false || menu.disabled) return [];
      return [{ icon, path, title: menu.name }];
    });
    return items.length > 0 ? [{ items, title }] : [];
  }),
);
</script>

<template>
  <Page content-class="mx-auto w-full max-w-[1440px] space-y-5 sm:p-6">
    <WorkbenchHeader
      :avatar="user.userInfo?.avatar"
      class="border border-border lg:items-center"
    >
      <template #title>你好，{{ user.userInfo?.realName }}</template>
      <template #description>@{{ auth.profile?.username }}</template>
      <template #actions>
        <VbenButton as-child class="gap-2" variant="outline">
          <RouterLink :to="{ name: 'Profile' }">
            <UserRoundPen class="size-4 text-primary" aria-hidden="true" />
            <span class="text-foreground">个人中心</span>
            <ChevronRight
              class="size-4 text-muted-foreground"
              aria-hidden="true"
            />
          </RouterLink>
        </VbenButton>
      </template>
    </WorkbenchHeader>
    <section v-if="shortcuts.length" aria-labelledby="workspace-shortcuts">
      <h2 id="workspace-shortcuts" class="mb-3 text-lg font-semibold">
        快捷入口
      </h2>
      <div
        class="grid grid-cols-[repeat(auto-fit,minmax(min(100%,20rem),1fr))] gap-4"
      >
        <Card
          v-for="group in shortcuts"
          :key="group.title"
          :title="group.title"
          class="min-w-0"
        >
          <div
            class="grid grid-cols-[repeat(auto-fit,minmax(min(100%,9.5rem),1fr))] gap-3"
          >
            <VbenButton
              v-for="item in group.items"
              :key="item.path"
              as-child
              class="group h-14 min-w-0 justify-start gap-2 px-2 shadow-none sm:px-3"
              variant="outline"
            >
              <RouterLink :to="item.path">
                <span
                  class="grid size-8 shrink-0 place-items-center rounded-md bg-primary/10 text-primary"
                >
                  <component
                    :is="item.icon"
                    class="size-4"
                    aria-hidden="true"
                  />
                </span>
                <span
                  v-text="item.title"
                  class="min-w-0 flex-1 truncate text-foreground"
                  :title="item.title"
                ></span>
                <ChevronRight
                  class="size-4 shrink-0 text-muted-foreground transition-transform group-hover:translate-x-0.5 motion-reduce:transition-none"
                  aria-hidden="true"
                />
              </RouterLink>
            </VbenButton>
          </div>
        </Card>
      </div>
    </section>
  </Page>
</template>
