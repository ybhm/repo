<template>
  <div class="json-viewer">
    <div class="json-viewer-header">
      <el-button size="small" @click="copyJson">
        <el-icon><DocumentCopy /></el-icon>
        Copy
      </el-button>
      <el-button size="small" @click="downloadJson">
        <el-icon><Download /></el-icon>
        Download
      </el-button>
    </div>
    <pre>{{ formattedJson }}</pre>
  </div>
</template>

<script setup lang="ts">
import { computed } from 'vue'
import { DocumentCopy, Download } from '@element-plus/icons-vue'
import { ElMessage } from 'element-plus'

interface Props {
  data: any
  title?: string
}

const props = defineProps<Props>()

const formattedJson = computed(() => {
  try {
    return JSON.stringify(props.data, null, 2)
  } catch (error) {
    return String(props.data)
  }
})

const copyJson = () => {
  navigator.clipboard.writeText(formattedJson.value)
  ElMessage.success('Copied to clipboard')
}

const downloadJson = () => {
  const blob = new Blob([formattedJson.value], { type: 'application/json' })
  const url = URL.createObjectURL(blob)
  const link = document.createElement('a')
  link.href = url
  link.download = `${props.title || 'data'}.json`
  link.click()
  URL.revokeObjectURL(url)
  ElMessage.success('Download started')
}
</script>

<style scoped>
.json-viewer {
  border: 1px solid #dcdfe6;
  border-radius: 4px;
  overflow: hidden;
}

.json-viewer-header {
  background-color: #f5f7fa;
  padding: 10px;
  border-bottom: 1px solid #dcdfe6;
  display: flex;
  gap: 10px;
  justify-content: flex-end;
}

pre {
  margin: 0;
  padding: 15px;
  background-color: #fff;
  overflow: auto;
  max-height: 600px;
  font-family: 'Courier New', monospace;
  font-size: 13px;
  line-height: 1.5;
}
</style>

