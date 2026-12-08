<template>
  <div ref="el" class="chart"></div>
</template>

<script setup>
import { onBeforeUnmount, onMounted, ref, watch } from "vue";
import * as echarts from "echarts";

const props = defineProps({
  option: { type: Object, default: () => ({}) },
  theme: { type: String, default: "default" },
});
const el = ref(null);
let chart;

onMounted(() => {
  initChart();
  window.addEventListener("resize", resize);
});

watch(
  () => props.option,
  (opt) => chart && chart.setOption(themedOption(opt || {}), true),
  { deep: true }
);

watch(
  () => props.theme,
  () => {
    if (!el.value) return;
    initChart();
  },
);

onBeforeUnmount(() => {
  window.removeEventListener("resize", resize);
  chart?.dispose();
});

function resize() {
  chart?.resize();
}

function initChart() {
  chart?.dispose();
  chart = echarts.init(el.value);
  chart.setOption(themedOption(props.option || {}), true);
}

/** 暗色背景用中低亮度、降饱和色，避免霓虹刺眼 */
const SCREEN_PALETTE = [
  "#8fa3c4",
  "#7eae9a",
  "#c4a574",
  "#a48fb0",
  "#79a8b5",
  "#b08a78",
  "#8a9a72",
  "#9a8490",
  "#6f95a8",
  "#b09c6e",
  "#8790a8",
  "#9a7f8c",
];

function softenHex(color, idx = 0) {
  if (!color || typeof color !== "string") return SCREEN_PALETTE[idx % SCREEN_PALETTE.length];
  const raw = color.trim();
  // 近白 / 高亮色 → 换柔和色
  if (/^#fff(f)?$/i.test(raw) || /^#f[5-9a-f]{5}$/i.test(raw) || /^#e[89a-f][d-f]/i.test(raw)) {
    return SCREEN_PALETTE[idx % SCREEN_PALETTE.length];
  }
  return raw;
}

function themedOption(option) {
  if (props.theme !== "screen") return option;
  const next = { ...option };
  const axis = (value) => {
    if (!value) return value;
    const item = {
      ...value,
      axisLine: {
        show: value.axisLine?.show !== false,
        ...(value.axisLine || {}),
        lineStyle: { ...(value.axisLine?.lineStyle || {}), color: "rgba(226, 232, 255, .42)" },
      },
      axisTick: { ...(value.axisTick || {}), lineStyle: { color: "rgba(226, 232, 255, .35)" } },
      axisLabel: {
        ...(value.axisLabel || {}),
        color: "rgba(245, 240, 255, .88)",
        fontSize: value.axisLabel?.fontSize ?? 11,
      },
      splitLine: {
        show: value.splitLine?.show !== false,
        ...(value.splitLine || {}),
        lineStyle: {
          ...(value.splitLine?.lineStyle || {}),
          color: "rgba(196, 181, 253, .16)",
          type: value.splitLine?.lineStyle?.type || "dashed",
        },
      },
      nameTextStyle: { ...(value.nameTextStyle || {}), color: "rgba(237, 233, 254, .78)" },
    };
    return item;
  };
  next.backgroundColor = "transparent";
  // 保留业务色（课室配色）；仅在未指定时用柔和调色板兜底
  if (!option.color?.length) next.color = SCREEN_PALETTE;
  else next.color = option.color.map((c, i) => softenHex(c, i));
  next.textStyle = { ...(next.textStyle || {}), color: "rgba(245, 240, 255, .92)" };
  next.tooltip = {
    ...(next.tooltip || {}),
    backgroundColor: "rgba(18, 12, 34, .94)",
    borderColor: "rgba(196, 181, 253, .35)",
    textStyle: { color: "rgba(245, 240, 255, .95)", fontSize: 12 },
  };
  next.legend = {
    ...(next.legend || {}),
    textStyle: {
      ...(next.legend?.textStyle || {}),
      color: "rgba(245, 240, 255, .9)",
      fontSize: next.legend?.textStyle?.fontSize ?? 12,
    },
    pageTextStyle: { color: "rgba(237, 233, 254, .78)" },
    pageIconColor: "rgba(196, 181, 253, .85)",
    pageIconInactiveColor: "rgba(196, 181, 253, .28)",
  };
  if (next.title && typeof next.title === "object") {
    next.title = {
      ...next.title,
      textStyle: {
        ...(next.title.textStyle || {}),
        color: next.title.textStyle?.color || "rgba(237, 233, 254, .72)",
      },
    };
  }
  next.xAxis = Array.isArray(next.xAxis) ? next.xAxis.map(axis) : axis(next.xAxis);
  next.yAxis = Array.isArray(next.yAxis) ? next.yAxis.map(axis) : axis(next.yAxis);
  next.series = (next.series || []).map((series, idx) => {
    const baseLine = series.lineStyle || {};
    const baseItem = series.itemStyle || {};
    const isPie = series.type === "pie";
    // 饼图按扇区上色，禁止整系列强制单色（否则会糊成一块）
    if (isPie) {
      const data = Array.isArray(series.data)
        ? series.data.map((d, i) => {
            if (!d || typeof d !== "object") return d;
            const own = d.itemStyle?.color;
            return {
              ...d,
              itemStyle: {
                ...(d.itemStyle || {}),
                color: own ? softenHex(own, i) : SCREEN_PALETTE[i % SCREEN_PALETTE.length],
                opacity: d.itemStyle?.opacity ?? 0.95,
              },
            };
          })
        : series.data;
      return {
        ...series,
        data,
        itemStyle: { ...baseItem, opacity: baseItem.opacity ?? 0.95 },
        label: {
          ...(series.label || {}),
          color: "rgba(245, 240, 255, .9)",
          fontSize: series.label?.fontSize ?? 12,
        },
        labelLine: {
          ...(series.labelLine || {}),
          lineStyle: { color: "rgba(196, 181, 253, .45)" },
        },
      };
    }
    const soft = softenHex(series.itemStyle?.color || series.lineStyle?.color, idx);
    const isLine = series.type === "line";
    return {
      ...series,
      // 空值不画点，避免左侧出现游离圆点
      showSymbol: series.showSymbol ?? isLine,
      showAllSymbol: series.showAllSymbol ?? false,
      symbol: series.symbol || (isLine ? "circle" : series.symbol),
      symbolSize: Math.max(series.symbolSize ?? 0, isLine ? 7 : series.symbolSize ?? 0) || series.symbolSize,
      itemStyle: { ...baseItem, color: soft, opacity: baseItem.opacity ?? 0.95 },
      lineStyle: {
        ...baseLine,
        color: soft,
        width: Math.max(baseLine.width ?? 2, 2.75),
        opacity: baseLine.opacity ?? 0.95,
      },
      label: {
        ...(series.label || {}),
        color: "rgba(245, 240, 255, .9)",
        fontSize: series.label?.fontSize ?? 11,
      },
      // 面积/散点等避免高亮发光
      areaStyle: series.areaStyle
        ? { ...series.areaStyle, opacity: Math.min(series.areaStyle.opacity ?? 0.18, 0.22) }
        : series.areaStyle,
      emphasis: {
        ...(series.emphasis || {}),
        focus: series.emphasis?.focus || "series",
        lineStyle: { width: Math.max(baseLine.width ?? 2, 3.25) },
      },
    };
  });
  return next;
}
</script>

<style scoped>
.chart { width: 100%; height: 240px; }
</style>
