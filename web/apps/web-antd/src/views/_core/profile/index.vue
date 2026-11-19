<script setup lang="ts">
import { computed } from 'vue';

import { Page, VbenAvatar, VbenDescriptions } from '@vben/common-ui';
import { useUserStore } from '@vben/stores';

import { Alert, Card, TabPane, Tabs } from 'ant-design-vue';

import { useAuthStore } from '#/store';

import PasswordSetting from './password-setting.vue';

const user = useUserStore();
const auth = useAuthStore();
const details = computed(() => [
  { content: auth.profile?.username ?? '—', label: '用户名' },
  { content: auth.profile?.nickname || '—', label: '昵称' },
  {
    content: auth.profile?.id ?? '—',
    label: '用户 ID',
    span: 'filled' as const,
  },
]);
</script>

<template>
  <Page content-class="mx-auto w-full max-w-[1200px] sm:p-6" title="个人中心">
    <div class="grid items-start gap-4 lg:grid-cols-[240px_minmax(0,1fr)]">
      <Card :body-style="{ padding: 0 }" class="overflow-hidden">
        <div
          class="flex items-center gap-4 bg-gradient-to-b from-primary/10 to-card px-5 py-6 lg:flex-col lg:py-8 lg:text-center"
        >
          <VbenAvatar
            :alt="user.userInfo?.realName ?? '我的头像'"
            :src="user.userInfo?.avatar ?? ''"
            class="size-16 rounded-full ring-4 ring-background lg:size-20"
          />
          <div class="min-w-0">
            <h2 class="break-all text-lg font-semibold">
              {{ user.userInfo?.realName }}
            </h2>
            <p class="m-0 break-all text-sm text-muted-foreground">
              @{{ auth.profile?.username }}
            </p>
          </div>
        </div>
      </Card>
      <Card class="min-w-0">
        <Tabs default-active-key="basic" destroy-inactive-tab-pane>
          <TabPane key="basic" tab="基本资料">
            <VbenDescriptions
              :colon="false"
              :column="{ xs: 1, md: 2 }"
              :items="details"
              class="py-2"
              layout="vertical"
            />
          </TabPane>
          <TabPane key="password" tab="修改密码">
            <Alert
              class="mb-5"
              message="保存新密码后，需要重新登录。"
              show-icon
              type="info"
            />
            <PasswordSetting class="max-w-lg" />
          </TabPane>
        </Tabs>
      </Card>
    </div>
  </Page>
</template>
