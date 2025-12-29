<template>
  <div class="data-viewer-page">
    <!-- Page Header -->
    <el-card class="header-card">
      <template #header>
        <div class="card-header">
          <div class="header-left">
            <el-icon><DocumentCopy /></el-icon>
            <span>Data Viewer</span>
          </div>
          <div class="header-right">
            <el-button @click="loadAvailableEDRs" :icon="Refresh" circle />
          </div>
        </div>
      </template>
      <el-alert type="info" :closable="false">
        <template #title>
          Use EDR (Endpoint Data Reference) tokens to fetch data from provider dataplanes. 
          Select an EDR from the list or manually enter endpoint and token information.
        </template>
      </el-alert>
    </el-card>

    <!-- Available EDRs -->
    <el-card class="table-card" v-if="availableEDRs.length > 0">
      <template #header>
        <div class="section-header">
          <el-icon><Key /></el-icon>
          <span>Available EDRs ({{ availableEDRs.length }})</span>
        </div>
      </template>
      <el-table :data="availableEDRs" v-loading="loading" style="width: 100%">
        <el-table-column prop="@id" label="EDR ID" width="180" show-overflow-tooltip>
          <template #default="scope">
            {{ truncateId(scope.row['@id']) }}
          </template>
        </el-table-column>
        <el-table-column prop="assetId" label="Asset ID" width="150" />
        <el-table-column prop="agreementId" label="Agreement ID" width="180" show-overflow-tooltip>
          <template #default="scope">
            {{ truncateId(scope.row.agreementId) }}
          </template>
        </el-table-column>
        <el-table-column prop="providerId" label="Provider" width="250" show-overflow-tooltip />
        <el-table-column label="Actions" width="200" fixed="right">
          <template #default="scope">
            <el-button 
              size="small" 
              type="primary" 
              @click="selectEDR(scope.row)"
              :icon="Download"
            >
              Fetch Data
            </el-button>
          </template>
        </el-table-column>
      </el-table>
    </el-card>

    <!-- Manual Entry -->
    <el-card class="table-card">
      <template #header>
        <div class="section-header">
          <el-icon><Edit /></el-icon>
          <span>Manual Data Fetch</span>
        </div>
      </template>
      
      <el-form :model="fetchForm" label-width="180px" class="manual-entry">
        <el-form-item label="Data Endpoint URL" required>
          <el-input 
            v-model="fetchForm.endpoint" 
            placeholder="http://localhost:12001/api/public"
          />
          <span class="form-hint">Example: http://localhost:12001/api/public or http://localhost:12002/api/public</span>
        </el-form-item>
        <el-form-item label="Authorization Token" required>
          <el-input
            v-model="fetchForm.token"
            type="textarea"
            :rows="4"
            placeholder="Paste EDR authorization token here (no 'Bearer' prefix)"
          />
          <span class="form-hint">⚠️ Important: Do NOT add "Bearer" prefix to the token</span>
        </el-form-item>
        <el-form-item>
          <el-button 
            type="primary" 
            @click="fetchData" 
            :loading="fetching"
            :icon="Download"
            size="large"
          >
            Fetch Data
          </el-button>
          <el-button @click="clearForm" size="large">Clear</el-button>
        </el-form-item>
      </el-form>
    </el-card>

    <!-- Data Display -->
    <el-card class="table-card" v-if="fetchedData">
      <template #header>
        <div class="card-header">
          <div class="section-header">
            <el-icon><DataAnalysis /></el-icon>
            <span>Fetched Data</span>
          </div>
          <div class="header-right">
            <el-button 
              size="small" 
              :icon="CopyDocument" 
              @click="copyToClipboard(JSON.stringify(fetchedData, null, 2))"
            >
              Copy JSON
            </el-button>
            <el-button 
              size="small" 
              :icon="Download" 
              @click="downloadData"
            >
              Download
            </el-button>
          </div>
        </div>
      </template>

      <!-- Data Type Tabs -->
      <el-tabs v-model="activeTab" type="border-card">
        <!-- JSON View -->
        <el-tab-pane label="JSON View" name="json">
          <div class="json-viewer">
            <pre class="json-content">{{ JSON.stringify(fetchedData, null, 2) }}</pre>
          </div>
        </el-tab-pane>

        <!-- Table View (if array) -->
        <el-tab-pane label="Table View" name="table" v-if="Array.isArray(fetchedData)">
          <el-table 
            :data="fetchedData" 
            style="width: 100%"
            :max-height="500"
            border
          >
            <el-table-column
              v-for="(value, key) in getTableColumns(fetchedData)"
              :key="key"
              :prop="key"
              :label="formatColumnName(key)"
              show-overflow-tooltip
            >
              <template #default="scope">
                <span v-if="typeof scope.row[key] === 'boolean'">
                  <el-tag :type="scope.row[key] ? 'success' : 'info'" size="small">
                    {{ scope.row[key] }}
                  </el-tag>
                </span>
                <span v-else-if="typeof scope.row[key] === 'object'">
                  <el-button size="small" text @click="viewObject(scope.row[key])">
                    View Object
                  </el-button>
                </span>
                <span v-else>{{ scope.row[key] }}</span>
              </template>
            </el-table-column>
          </el-table>
        </el-tab-pane>

        <!-- Raw Text View -->
        <el-tab-pane label="Raw Text" name="raw">
          <el-input
            v-model="rawDataText"
            type="textarea"
            :rows="20"
            readonly
          />
        </el-tab-pane>
      </el-tabs>

      <!-- Metadata -->
      <el-descriptions :column="3" border style="margin-top: 20px" size="small">
        <el-descriptions-item label="Data Type">
          <el-tag>{{ getDataType(fetchedData) }}</el-tag>
        </el-descriptions-item>
        <el-descriptions-item label="Items Count" v-if="Array.isArray(fetchedData)">
          {{ fetchedData.length }}
        </el-descriptions-item>
        <el-descriptions-item label="Size">
          {{ dataSize }}
        </el-descriptions-item>
        <el-descriptions-item label="Fetched At" :span="3">
          {{ fetchMetadata.fetchedAt }}
        </el-descriptions-item>
        <el-descriptions-item label="Source Endpoint" :span="3">
          {{ fetchMetadata.endpoint }}
        </el-descriptions-item>
        <el-descriptions-item label="Response Time" v-if="fetchMetadata.responseTime">
          <el-tag type="success">{{ fetchMetadata.responseTime }}ms</el-tag>
        </el-descriptions-item>
      </el-descriptions>
    </el-card>

    <!-- Empty State -->
    <el-empty 
      v-if="!fetchedData && !loading" 
      description="No data fetched yet. Select an EDR or enter endpoint details above."
      :image-size="200"
    />

    <!-- Object Viewer Dialog -->
    <el-dialog v-model="objectViewerVisible" title="Object Details" width="60%">
      <pre class="json-content">{{ JSON.stringify(selectedObject, null, 2) }}</pre>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import {
  DocumentCopy, Refresh, Key, Download, Edit, DataAnalysis,
  CopyDocument
} from '@element-plus/icons-vue'
import { ElMessage } from 'element-plus'
import { useRoute } from 'vue-router'
import axios from 'axios'
import { queryCachedEDRs, getEDRDataAddress } from '@/api/management'
import type { EDR, EDRDataAddress } from '@/api/types/management.types'

const route = useRoute()

const loading = ref(false)
const fetching = ref(false)
const availableEDRs = ref<EDR[]>([])
const fetchedData = ref<any>(null)
const activeTab = ref('json')
const objectViewerVisible = ref(false)
const selectedObject = ref<any>(null)

const fetchForm = ref({
  endpoint: '',
  token: ''
})

const fetchMetadata = ref({
  fetchedAt: '',
  endpoint: '',
  responseTime: 0
})

const rawDataText = computed(() => {
  return JSON.stringify(fetchedData.value, null, 2)
})

const dataSize = computed(() => {
  if (!fetchedData.value) return '0 Bytes'
  const jsonString = JSON.stringify(fetchedData.value)
  const bytes = new Blob([jsonString]).size
  return formatBytes(bytes)
})

// Load available EDRs
const loadAvailableEDRs = async () => {
  loading.value = true
  try {
    const result: any = await queryCachedEDRs({ limit: 100 })
    availableEDRs.value = result
    ElMessage.success(`Loaded ${result.length} available EDRs`)
  } catch (error) {
    console.error('Failed to load EDRs:', error)
    ElMessage.error('Failed to load EDRs')
  } finally {
    loading.value = false
  }
}

// Select an EDR and fetch its token
const selectEDR = async (edr: EDR) => {
  try {
    const result: any = await getEDRDataAddress(edr.transferProcessId)
    
    // Pre-fill the form with EDR data
    fetchForm.value.endpoint = result.endpoint
    fetchForm.value.token = result.authorization
    
    ElMessage.success('EDR token loaded! Click "Fetch Data" to retrieve the data.')
    
    // Scroll to the form
    document.querySelector('.manual-entry')?.scrollIntoView({ behavior: 'smooth' })
  } catch (error) {
    console.error('Failed to get EDR data address:', error)
    ElMessage.error('Failed to get EDR token')
  }
}

// Convert absolute dataplane URL to proxy path
const convertToProxyPath = (endpoint: string): string => {
  // Convert absolute URLs to relative proxy paths to avoid CORS
  if (endpoint.includes('localhost:12001') || endpoint.includes(':12001')) {
    return '/dataplane/qna'
  } else if (endpoint.includes('localhost:12002') || endpoint.includes(':12002')) {
    return '/dataplane/mfg'
  } else if (endpoint.includes('localhost:11001') || endpoint.includes(':11001')) {
    return '/dataplane/consumer'
  }
  
  // If it's already a relative path, return as-is
  if (endpoint.startsWith('/')) {
    return endpoint
  }
  
  // Fallback: try to use it as-is (might fail with CORS)
  return endpoint
}

// Fetch data using endpoint and token
const fetchData = async () => {
  if (!fetchForm.value.endpoint || !fetchForm.value.token) {
    ElMessage.warning('Please enter both endpoint URL and authorization token')
    return
  }

  fetching.value = true
  const startTime = Date.now()
  
  try {
    // Convert endpoint to proxy path to avoid CORS
    const proxyEndpoint = convertToProxyPath(fetchForm.value.endpoint)
    
    // Per MVD README 7.8: Do NOT add "Bearer" prefix
    const response = await axios.get(proxyEndpoint, {
      headers: {
        'Authorization': fetchForm.value.token
      }
    })

    fetchedData.value = response.data
    fetchMetadata.value = {
      fetchedAt: new Date().toLocaleString(),
      endpoint: fetchForm.value.endpoint,
      responseTime: Date.now() - startTime
    }

    ElMessage.success(`Data fetched successfully! (${Date.now() - startTime}ms)`)
    
    // Auto-switch to appropriate tab
    if (Array.isArray(response.data)) {
      activeTab.value = 'table'
    } else {
      activeTab.value = 'json'
    }
  } catch (error: any) {
    console.error('Failed to fetch data:', error)
    if (error.response?.status === 401 || error.response?.status === 403) {
      ElMessage.error('Authentication failed. Token may be expired or invalid.')
    } else if (error.response?.status === 404) {
      ElMessage.error('Endpoint not found. Check the URL.')
    } else {
      ElMessage.error('Failed to fetch data from endpoint')
    }
  } finally {
    fetching.value = false
  }
}

// Clear form
const clearForm = () => {
  fetchForm.value.endpoint = ''
  fetchForm.value.token = ''
  fetchedData.value = null
}

// Get table columns from array data
const getTableColumns = (data: any[]) => {
  if (data.length === 0) return {}
  
  // Get all unique keys from all objects
  const columns: Record<string, boolean> = {}
  data.forEach(item => {
    Object.keys(item).forEach(key => {
      columns[key] = true
    })
  })
  
  return columns
}

// Format column name for display
const formatColumnName = (key: string): string => {
  // Convert camelCase or snake_case to Title Case
  return key
    .replace(/([A-Z])/g, ' $1')
    .replace(/_/g, ' ')
    .replace(/^./, str => str.toUpperCase())
    .trim()
}

// View nested object
const viewObject = (obj: any) => {
  selectedObject.value = obj
  objectViewerVisible.value = true
}

// Get data type
const getDataType = (data: any): string => {
  if (Array.isArray(data)) return `Array (${data.length} items)`
  if (typeof data === 'object') return 'Object'
  return typeof data
}

// Format bytes
const formatBytes = (bytes: number): string => {
  if (bytes === 0) return '0 Bytes'
  const k = 1024
  const sizes = ['Bytes', 'KB', 'MB', 'GB']
  const i = Math.floor(Math.log(bytes) / Math.log(k))
  return Math.round(bytes / Math.pow(k, i) * 100) / 100 + ' ' + sizes[i]
}

// Truncate ID
const truncateId = (id: string) => {
  if (!id) return '-'
  if (id.length <= 20) return id
  return `${id.substring(0, 10)}...${id.substring(id.length - 7)}`
}

// Copy to clipboard
const copyToClipboard = async (text: string) => {
  try {
    await navigator.clipboard.writeText(text)
    ElMessage.success('Copied to clipboard!')
  } catch (error) {
    ElMessage.error('Failed to copy to clipboard')
  }
}

// Download data as JSON file
const downloadData = () => {
  const dataStr = JSON.stringify(fetchedData.value, null, 2)
  const blob = new Blob([dataStr], { type: 'application/json' })
  const url = URL.createObjectURL(blob)
  const link = document.createElement('a')
  link.href = url
  link.download = `data-${Date.now()}.json`
  document.body.appendChild(link)
  link.click()
  document.body.removeChild(link)
  URL.revokeObjectURL(url)
  ElMessage.success('Data downloaded successfully!')
}

onMounted(() => {
  loadAvailableEDRs()
  
  // Auto-fill from query params if coming from Transfers page
  if (route.query.endpoint && route.query.token) {
    fetchForm.value.endpoint = route.query.endpoint as string
    fetchForm.value.token = route.query.token as string
    
    // Auto-fetch data
    ElMessage.info('Fetching data with EDR token...')
    setTimeout(() => {
      fetchData()
    }, 500)
  }
})
</script>

<style scoped>
.data-viewer-page {
  padding: 20px;
}

/* Header Card */
.header-card {
  margin-bottom: 20px;
}

.card-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
}

.header-left {
  display: flex;
  align-items: center;
  gap: 10px;
  font-size: 16px;
  font-weight: 600;
}

.header-right {
  display: flex;
  gap: 10px;
}

/* Table Card */
.table-card {
  margin-bottom: 20px;
}

.section-header {
  display: flex;
  align-items: center;
  gap: 8px;
  font-weight: 600;
  font-size: 16px;
}

/* Manual Entry */
.manual-entry {
  scroll-margin-top: 20px;
}

/* JSON Viewer */
.json-viewer {
  max-height: 600px;
  overflow: auto;
}

.json-content {
  background-color: #f5f7fa;
  padding: 15px;
  border-radius: 4px;
  overflow: auto;
  font-size: 13px;
  line-height: 1.6;
  color: #303133;
  border: 1px solid #e4e7ed;
  margin: 0;
  font-family: 'Monaco', 'Courier New', monospace;
}

/* Scrollbar styling */
.json-viewer::-webkit-scrollbar {
  width: 8px;
  height: 8px;
}

.json-viewer::-webkit-scrollbar-track {
  background: #f1f1f1;
  border-radius: 4px;
}

.json-viewer::-webkit-scrollbar-thumb {
  background: #888;
  border-radius: 4px;
}

.json-viewer::-webkit-scrollbar-thumb:hover {
  background: #555;
}

/* Table styling */
:deep(.el-table) {
  font-size: 13px;
}

:deep(.el-table th) {
  background-color: #fafafa;
  font-weight: 600;
}

/* Tabs styling */
:deep(.el-tabs--border-card) {
  box-shadow: none;
}

:deep(.el-tabs__content) {
  padding: 20px;
}

/* Form styling */
:deep(.el-form-item__label) {
  font-weight: 500;
}

:deep(.el-textarea__inner) {
  font-family: 'Monaco', 'Courier New', monospace;
  font-size: 12px;
}

/* Alert styling */
:deep(.el-alert__title) {
  font-size: 14px;
  line-height: 1.6;
}

/* Form hints */
.form-hint {
  font-size: 12px;
  color: #909399;
  margin-top: 5px;
  display: block;
  line-height: 1.4;
}
</style>

