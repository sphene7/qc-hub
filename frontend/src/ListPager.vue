<template>
  <div v-if="total > 0" class="smp-pagination">
    <button type="button" :disabled="page <= 1" @click="$emit('update:page', page - 1)">上一页</button>
    <span>第 {{ page }} / {{ pages }} 页 · 共 {{ total }} 条</span>
    <button type="button" :disabled="page >= pages" @click="$emit('update:page', page + 1)">下一页</button>
    <label class="smp-page-size">
      每页
      <select :value="pageSize" @change="onSize">
        <option v-for="n in options" :key="n" :value="n">{{ n }}</option>
      </select>
      条
    </label>
  </div>
</template>

<script setup>
import { computed } from "vue";

const props = defineProps({
  total: { type: Number, default: 0 },
  page: { type: Number, default: 1 },
  pageSize: { type: Number, default: 50 },
  options: { type: Array, default: () => [20, 50, 100, 200, 500] },
});

const emit = defineEmits(["update:page", "update:pageSize"]);

const pages = computed(() => Math.max(1, Math.ceil(props.total / props.pageSize)));

function onSize(event) {
  emit("update:pageSize", Number(event.target.value));
  emit("update:page", 1);
}
</script>
