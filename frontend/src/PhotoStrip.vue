<template>
  <span v-if="items.length" class="photo-strip" :class="size">
    <span
      v-for="(img, i) in items"
      :key="i"
      class="photo-hover"
      @mouseenter="show(i, $event)"
      @mouseleave="hide"
      @click.stop
    >
      <img class="photo-thumb" :src="img.src" :alt="img.name || '不良图片'" />
    </span>
    <teleport to="body">
      <img
        v-if="zoom"
        class="photo-zoom"
        :style="{ left: zoom.left + 'px', top: zoom.top + 'px' }"
        :src="zoom.src"
        alt=""
      />
    </teleport>
  </span>
  <span v-else class="photo-empty">-</span>
</template>

<script setup>
import { computed, onBeforeUnmount, ref } from "vue";

const props = defineProps({
  images: { type: Array, default: () => [] },
  size: { type: String, default: "sm" },
});

const items = computed(() =>
  (props.images || []).filter((img) => img && typeof img.src === "string" && img.src.startsWith("data:image/")),
);

const zoom = ref(null);

function show(index, event) {
  const img = items.value[index];
  if (!img) return;
  const rect = event.currentTarget.getBoundingClientRect();
  const width = 320;
  const height = 320;
  let left = rect.right + 10;
  if (left + width > window.innerWidth - 8) left = Math.max(8, rect.left - width - 10);
  let top = rect.top;
  if (top + height > window.innerHeight - 8) top = Math.max(8, window.innerHeight - height - 8);
  zoom.value = { src: img.src, left, top };
}

function hide() {
  zoom.value = null;
}

onBeforeUnmount(hide);
</script>
