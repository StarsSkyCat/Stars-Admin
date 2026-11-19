<script setup lang="ts">
import type { UploadProps } from 'ant-design-vue';

import type { ActionItem } from '@vben/common-ui';

import type { UploadedFile } from '#/api/system/files';

import { computed, ref, shallowRef } from 'vue';

import { Page } from '@vben/common-ui';
import { Inbox } from '@vben/icons';

import {
  Button,
  Card,
  Input,
  message,
  Space,
  Table,
  Upload,
} from 'ant-design-vue';

import { downloadFile, removeFile, uploadFile } from '#/api/system/files';
import RowActions from '#/components/row-actions.vue';
import { canAccess } from '#/router/access';
import { useAuthStore } from '#/store';

import { confirmAction, saveBlob } from '../resource-view';
import { formatDate, showError } from '../shared';

const auth = useAuthStore();
const allowed = (action: string) =>
  canAccess(auth.profile, `sys:file:${action}`);
const receipts = shallowRef<UploadedFile[]>([]);
const selection = shallowRef<File>();
const fileId = ref('');
const busy = ref(false);
const canManageFiles = computed(() => allowed('get') || allowed('remove'));
const columns = computed(() => [
  { dataIndex: 'originalName', key: 'originalName', title: '文件名' },
  { dataIndex: 'id', key: 'id', title: '文件 ID' },
  { dataIndex: 'size', key: 'size', title: '大小（字节）' },
  { dataIndex: 'createdAt', key: 'createdAt', title: '上传时间' },
  ...(canManageFiles.value
    ? [{ key: 'actions', title: '操作', width: 160 }]
    : []),
]);
const beforeUpload: NonNullable<UploadProps['beforeUpload']> = (file) => {
  selection.value = file;
  return false;
};

async function upload() {
  if (!selection.value || busy.value) return;
  busy.value = true;
  try {
    const result = await uploadFile(selection.value);
    receipts.value = [
      result,
      ...receipts.value.filter(({ id }) => id !== result.id),
    ];
    fileId.value = result.id;
    selection.value = undefined;
    message.success('上传成功');
  } catch (error) {
    showError(error);
  } finally {
    busy.value = false;
  }
}

function validId(value: string) {
  const id = value.trim();
  if (/^[1-9]\d{0,18}$/.test(id)) return id;
  message.warning('请输入有效的文件 ID');
}

async function getFile(value: string, name?: string) {
  const id = validId(value);
  if (!id || busy.value) return;
  busy.value = true;
  try {
    const result = await downloadFile(id);
    saveBlob(result.blob, name ?? result.filename ?? `文件-${id}`);
  } catch (error) {
    showError(error);
  } finally {
    busy.value = false;
  }
}

function remove(value: string) {
  const id = validId(value);
  if (!id || busy.value) return;
  confirmAction(
    `确认删除文件 ${id}？`,
    async () => {
      await removeFile(id);
      receipts.value = receipts.value.filter((receipt) => receipt.id !== id);
      if (fileId.value.trim() === id) fileId.value = '';
    },
    '文件已删除',
  );
}

function actions(row: UploadedFile): ActionItem[] {
  return allowed('get')
    ? [
        {
          disabled: busy.value,
          onClick: () => getFile(row.id, row.originalName),
          text: '下载',
        },
      ]
    : [];
}

function moreActions(row: UploadedFile): ActionItem[] {
  return allowed('remove')
    ? [
        {
          danger: true,
          disabled: busy.value,
          onClick: () => remove(row.id),
          text: '删除',
        },
      ]
    : [];
}
</script>

<template>
  <Page title="文件管理">
    <div
      class="mb-4 grid gap-4"
      :class="{ 'lg:grid-cols-2': allowed('add') && canManageFiles }"
    >
      <Card v-if="allowed('add')" title="上传文件" class="min-w-0">
        <Upload.Dragger
          :before-upload="beforeUpload"
          :disabled="busy"
          :file-list="[]"
          :show-upload-list="false"
        >
          <div class="flex flex-col items-center gap-2 px-3 py-2">
            <Inbox class="size-7 text-primary" aria-hidden="true" />
            <span class="break-all font-medium">
              {{ selection?.name ?? '点击选择文件或拖放到此处' }}
            </span>
          </div>
        </Upload.Dragger>
        <Button
          :disabled="!selection"
          :loading="busy"
          class="mt-4"
          type="primary"
          @click="upload"
        >
          上传
        </Button>
      </Card>
      <Card v-if="canManageFiles" title="按文件 ID 操作" class="min-w-0">
        <Input
          v-model:value="fileId"
          :maxlength="19"
          aria-label="文件 ID"
          inputmode="numeric"
          placeholder="输入文件 ID"
        />
        <Space class="mt-4" wrap>
          <Button
            v-if="allowed('get')"
            :disabled="busy"
            @click="getFile(fileId)"
          >
            下载文件
          </Button>
          <Button
            v-if="allowed('remove')"
            :disabled="busy"
            danger
            @click="remove(fileId)"
          >
            删除文件
          </Button>
        </Space>
      </Card>
    </div>
    <Card v-if="allowed('add')" title="本次上传">
      <Table
        :columns="columns"
        :data-source="receipts"
        :pagination="false"
        :scroll="{ x: 780 }"
        row-key="id"
      >
        <template #bodyCell="{ column, record }">
          <template v-if="column.key === 'createdAt'">
            {{ formatDate(record.createdAt) }}
          </template>
          <RowActions
            v-else-if="column.key === 'actions'"
            :actions="actions(record as UploadedFile)"
            :dropdown-actions="moreActions(record as UploadedFile)"
          />
        </template>
      </Table>
    </Card>
  </Page>
</template>
