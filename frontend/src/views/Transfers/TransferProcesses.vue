<template>
  <div class="transfers-page">
    <!-- Statistics Cards -->
    <el-row :gutter="20" class="stats-row">
      <el-col :span="6">
        <el-card shadow="hover" class="stat-card">
          <div class="stat-content">
            <el-icon :size="40" color="#409EFF"><Upload /></el-icon>
            <div class="stat-info">
              <div class="stat-value">{{ statistics.total }}</div>
              <div class="stat-label">Total Transfers</div>
            </div>
          </div>
        </el-card>
      </el-col>
      <el-col :span="6">
        <el-card shadow="hover" class="stat-card">
          <div class="stat-content">
            <el-icon :size="40" color="#67C23A"><CircleCheck /></el-icon>
            <div class="stat-info">
              <div class="stat-value">{{ statistics.started }}</div>
              <div class="stat-label">Started</div>
            </div>
          </div>
        </el-card>
      </el-col>
      <el-col :span="6">
        <el-card shadow="hover" class="stat-card">
          <div class="stat-content">
            <el-icon :size="40" color="#E6A23C"><Clock /></el-icon>
            <div class="stat-info">
              <div class="stat-value">{{ statistics.inProgress }}</div>
              <div class="stat-label">In Progress</div>
            </div>
          </div>
        </el-card>
      </el-col>
      <el-col :span="6">
        <el-card shadow="hover" class="stat-card">
          <div class="stat-content">
            <el-icon :size="40" color="#F56C6C"><CircleClose /></el-icon>
            <div class="stat-info">
              <div class="stat-value">{{ statistics.terminated }}</div>
              <div class="stat-label">Terminated</div>
            </div>
          </div>
        </el-card>
      </el-col>
    </el-row>

    <!-- Main Table Card -->
    <el-card class="table-card">
      <template #header>
        <div class="card-header">
          <div class="header-left">
            <el-icon><List /></el-icon>
            <span>Transfer Processes</span>
            <el-tag size="small" style="margin-left: 10px">
              Auto-refresh: 5s
            </el-tag>
          </div>
          <div class="header-right">
            <el-button @click="loadTransfers" :icon="Refresh" circle />
            <el-button type="primary" @click="openInitiateDialog">
              <el-icon><Upload /></el-icon>
              Initiate Transfer
            </el-button>
          </div>
        </div>
      </template>

      <!-- Filters -->
      <div class="filters">
        <el-input
          v-model="searchKeyword"
          placeholder="Search by ID, Asset ID, or Contract ID"
          :prefix-icon="Search"
          clearable
          style="width: 300px; margin-right: 10px"
        />
        <el-select
          v-model="stateFilter"
          placeholder="Filter by State"
          clearable
          style="width: 200px"
        >
          <el-option label="All States" value="" />
          <el-option label="Started" value="STARTED" />
          <el-option label="In Progress" value="IN_PROGRESS" />
          <el-option label="Completed" value="COMPLETED" />
          <el-option label="Terminated" value="TERMINATED" />
        </el-select>
      </div>

      <el-table :data="filteredTransfers" v-loading="loading" style="width: 100%">
        <el-table-column type="expand">
          <template #default="props">
            <div class="expand-content">
              <el-descriptions :column="2" border size="small">
                <el-descriptions-item label="Transfer ID" :span="2">
                  <el-tag>{{ props.row['@id'] }}</el-tag>
                  <el-button
                    size="small"
                    :icon="CopyDocument"
                    @click="copyToClipboard(props.row['@id'])"
                    text
                  />
                </el-descriptions-item>
                <el-descriptions-item label="Type">
                  {{ props.row['@type'] || 'TransferProcess' }}
                </el-descriptions-item>
                <el-descriptions-item label="Correlation ID" v-if="props.row.correlationId">
                  {{ props.row.correlationId }}
                </el-descriptions-item>
                <el-descriptions-item label="State Timestamp" v-if="props.row.stateTimestamp">
                  {{ formatTimestamp(props.row.stateTimestamp) }}
                </el-descriptions-item>
                <el-descriptions-item label="Created At" v-if="props.row.createdAt">
                  {{ formatTimestamp(props.row.createdAt) }}
                </el-descriptions-item>
                <el-descriptions-item label="Error Details" :span="2" v-if="props.row.errorDetail">
                  <el-alert type="error" :closable="false">
                    {{ props.row.errorDetail }}
                  </el-alert>
                </el-descriptions-item>
              </el-descriptions>
            </div>
          </template>
        </el-table-column>
        <el-table-column prop="@id" label="Transfer ID" width="180" show-overflow-tooltip>
          <template #default="scope">
            <el-link type="primary" @click="viewDetails(scope.row)">
              {{ truncateId(scope.row['@id']) }}
            </el-link>
          </template>
        </el-table-column>
        <el-table-column prop="state" label="State" width="150">
          <template #default="scope">
            <el-tag :type="getStateType(scope.row.state)" effect="dark">
              {{ scope.row.state }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="assetId" label="Asset ID" width="120" show-overflow-tooltip />
        <el-table-column prop="contractId" label="Contract ID" width="180" show-overflow-tooltip>
          <template #default="scope">
            <el-tag type="success" size="small">
              {{ truncateId(scope.row.contractId) }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column label="Created" width="180">
          <template #default="scope">
            {{ formatTimestamp(scope.row.createdAt) }}
          </template>
        </el-table-column>
        <el-table-column label="Actions" width="250" fixed="right">
          <template #default="scope">
            <el-button size="small" @click="viewDetails(scope.row)" :icon="View">
              Details
            </el-button>
            <el-button
              v-if="scope.row.state === 'STARTED'"
              size="small"
              type="success"
              @click="getEDR(scope.row['@id'])"
              :icon="Key"
            >
              Get EDR
            </el-button>
          </template>
        </el-table-column>
      </el-table>
    </el-card>

    <!-- Initiate Transfer Dialog -->
    <el-dialog v-model="dialogVisible" title="Initiate Data Transfer" width="60%">
      <el-alert type="info" :closable="false" style="margin-bottom: 20px">
        <template #title>
          Transfer requires a finalized contract agreement. All fields will be pre-filled if coming from a completed negotiation.
        </template>
      </el-alert>
      
      <el-form :model="transferForm" label-width="180px">
        <el-form-item label="Asset ID" required>
          <el-input v-model="transferForm.assetId" placeholder="asset-1" />
        </el-form-item>
        <el-form-item label="Contract Agreement ID" required>
          <el-input
            v-model="transferForm.contractId"
            placeholder="Agreement ID from finalized negotiation"
            type="textarea"
            :rows="2"
          />
        </el-form-item>
        <el-form-item label="Counter Party Address" required>
          <el-input v-model="transferForm.counterPartyAddress" placeholder="http://localhost:8192/api/dsp" />
        </el-form-item>
        <el-form-item label="Connector ID" required>
          <el-input v-model="transferForm.connectorId" placeholder="did:web:localhost%3A7093" />
        </el-form-item>
        <el-form-item label="Transfer Type">
          <el-select v-model="transferForm.transferType" style="width: 100%">
            <el-option label="HttpData-PULL" value="HttpData-PULL" />
            <el-option label="HttpData-PUSH" value="HttpData-PUSH" />
          </el-select>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">Cancel</el-button>
        <el-button type="primary" @click="handleInitiateTransfer" :loading="submitting">
          Initiate Transfer
        </el-button>
      </template>
    </el-dialog>

    <!-- EDR Data Address & Token Dialog -->
    <el-dialog v-model="dataAddressVisible" title="EDR - Authorization Token" width="70%">
      <el-card shadow="never" v-if="dataAddress">
        <template #header>
          <div class="section-header">
            <el-icon><Key /></el-icon>
            <span>Authorization Token</span>
          </div>
        </template>
        <el-alert type="success" :closable="false">
          <template #title>
            Use this token in the Authorization header to fetch data from the endpoint (no "Bearer" prefix!)
          </template>
        </el-alert>
        <div class="token-display">
          <el-input
            v-model="dataAddress.authorization"
            type="textarea"
            :rows="6"
            readonly
            class="token-textarea"
          />
          <el-button
            type="primary"
            :icon="CopyDocument"
            @click="copyToClipboard(dataAddress.authorization)"
            style="margin-top: 10px"
          >
            Copy Token
          </el-button>
        </div>
      </el-card>

      <el-card shadow="never" style="margin-top: 20px" v-if="dataAddress">
        <template #header>
          <div class="section-header">
            <el-icon><Link /></el-icon>
            <span>Endpoint Information</span>
          </div>
        </template>
        <el-descriptions :column="1" border>
          <el-descriptions-item label="Data Endpoint">
            <el-link :href="dataAddress.endpoint" type="primary" target="_blank">
              {{ dataAddress.endpoint }}
            </el-link>
          </el-descriptions-item>
          <el-descriptions-item label="Auth Type">
            <el-tag>{{ dataAddress.authType }}</el-tag>
          </el-descriptions-item>
          <el-descriptions-item label="Endpoint Type">
            {{ dataAddress.endpointType }}
          </el-descriptions-item>
        </el-descriptions>
      </el-card>

      <el-card shadow="never" style="margin-top: 20px">
        <template #header>
          <div class="section-header">
            <el-icon><Document /></el-icon>
            <span>How to Fetch Data</span>
          </div>
        </template>
        <el-alert type="warning" :closable="false">
          <pre class="code-block">curl -X GET {{ dataAddress?.endpoint || 'ENDPOINT_URL' }} \
  -H "Authorization: {{ dataAddress?.authorization ? dataAddress.authorization.substring(0, 50) + '...' : 'TOKEN' }}"</pre>
        </el-alert>
        <p style="margin-top: 10px; color: #909399; font-size: 13px;">
          <strong>Important:</strong> Do NOT add "Bearer" prefix to the authorization token.
        </p>
      </el-card>

      <template #footer>
        <el-button @click="dataAddressVisible = false">Close</el-button>
        <el-button 
          type="primary" 
          @click="openDataViewer"
          :icon="DataAnalysis"
        >
          Open in Data Viewer
        </el-button>
      </template>
    </el-dialog>

    <!-- Transfer Details Dialog -->
    <el-dialog
      v-model="detailsVisible"
      :title="`Transfer Details - ${selectedTransfer?.state || ''}`"
      width="70%"
      top="5vh"
    >
      <div v-if="selectedTransfer" class="transfer-details">
        <!-- Status Overview -->
        <el-card shadow="never" class="detail-section">
          <template #header>
            <div class="section-header">
              <el-icon><InfoFilled /></el-icon>
              <span>Status Overview</span>
            </div>
          </template>
          <el-result
            :icon="getResultIcon(selectedTransfer.state)"
            :title="selectedTransfer.state"
            :sub-title="`Transfer Process ${selectedTransfer['@id']}`"
          >
            <template #extra>
              <el-space>
                <el-tag :type="getStateType(selectedTransfer.state)" size="large" effect="dark">
                  {{ selectedTransfer.state }}
                </el-tag>
                <el-button
                  v-if="selectedTransfer.state === 'STARTED'"
                  type="success"
                  @click="getEDR(selectedTransfer['@id'])"
                  :icon="Key"
                >
                  Get EDR Token
                </el-button>
              </el-space>
            </template>
          </el-result>
        </el-card>

        <!-- Basic Information -->
        <el-card shadow="never" class="detail-section">
          <template #header>
            <div class="section-header">
              <el-icon><Document /></el-icon>
              <span>Transfer Information</span>
            </div>
          </template>
          <el-descriptions :column="2" border>
            <el-descriptions-item label="Transfer ID" :span="2">
              <el-tag type="primary">{{ selectedTransfer['@id'] }}</el-tag>
              <el-button
                size="small"
                :icon="CopyDocument"
                @click="copyToClipboard(selectedTransfer['@id'])"
                text
              >
                Copy
              </el-button>
            </el-descriptions-item>
            <el-descriptions-item label="Type">
              {{ selectedTransfer['@type'] || selectedTransfer.type }}
            </el-descriptions-item>
            <el-descriptions-item label="Correlation ID" v-if="selectedTransfer.correlationId">
              {{ selectedTransfer.correlationId }}
            </el-descriptions-item>
            <el-descriptions-item label="Asset ID">
              <el-tag>{{ selectedTransfer.assetId }}</el-tag>
            </el-descriptions-item>
            <el-descriptions-item label="Contract ID">
              <el-tag type="success">{{ truncateId(selectedTransfer.contractId) }}</el-tag>
            </el-descriptions-item>
            <el-descriptions-item label="Created At">
              {{ formatTimestamp(selectedTransfer.createdAt) }}
            </el-descriptions-item>
            <el-descriptions-item label="State Timestamp" v-if="selectedTransfer.stateTimestamp">
              {{ formatTimestamp(selectedTransfer.stateTimestamp) }}
            </el-descriptions-item>
          </el-descriptions>
        </el-card>

        <!-- Data Destination -->
        <el-card shadow="never" class="detail-section" v-if="selectedTransfer.dataDestination">
          <template #header>
            <div class="section-header">
              <el-icon><Position /></el-icon>
              <span>Data Destination</span>
            </div>
          </template>
          <el-descriptions :column="2" border>
            <el-descriptions-item label="Type">
              <el-tag>{{ selectedTransfer.dataDestination['@type'] || selectedTransfer.dataDestination.type }}</el-tag>
            </el-descriptions-item>
          </el-descriptions>
        </el-card>

        <!-- Error Details -->
        <el-card
          shadow="never"
          class="detail-section"
          v-if="selectedTransfer.errorDetail"
        >
          <template #header>
            <div class="section-header">
              <el-icon><WarningFilled /></el-icon>
              <span>Error Details</span>
            </div>
          </template>
          <el-alert type="error" :closable="false">
            {{ selectedTransfer.errorDetail }}
          </el-alert>
        </el-card>

        <!-- Raw JSON -->
        <el-card shadow="never" class="detail-section">
          <template #header>
            <div class="section-header">
              <el-icon><Tickets /></el-icon>
              <span>Raw JSON</span>
              <el-button
                size="small"
                :icon="CopyDocument"
                @click="copyToClipboard(JSON.stringify(selectedTransfer, null, 2))"
                style="margin-left: auto"
              >
                Copy All
              </el-button>
            </div>
          </template>
          <el-collapse>
            <el-collapse-item title="View Raw JSON Data" name="1">
              <pre class="json-content">{{ JSON.stringify(selectedTransfer, null, 2) }}</pre>
            </el-collapse-item>
          </el-collapse>
        </el-card>
      </div>

      <template #footer>
        <el-button @click="detailsVisible = false">Close</el-button>
        <el-button
          v-if="selectedTransfer?.state === 'STARTED'"
          type="success"
          @click="getEDR(selectedTransfer['@id'])"
        >
          Get EDR Token
        </el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted, onUnmounted } from 'vue'
import {
  Upload, Refresh, Search, List, View, Key, CircleCheck, Clock, CircleClose,
  InfoFilled, Document, CopyDocument, Link, Position, WarningFilled,
  Tickets, SuccessFilled, CircleCloseFilled, Loading, DataAnalysis
} from '@element-plus/icons-vue'
import { ElMessage } from 'element-plus'
import { useRoute, useRouter } from 'vue-router'
import {
  queryTransferProcesses,
  initiateTransfer,
  queryCachedEDRs,
  getEDRDataAddress
} from '@/api/management'
import type { TransferProcess, EDR, EDRDataAddress } from '@/api/types/management.types'

const route = useRoute()
const router = useRouter()
const loading = ref(false)
const submitting = ref(false)
const dialogVisible = ref(false)
const detailsVisible = ref(false)
const dataAddressVisible = ref(false)
const transfers = ref<TransferProcess[]>([])
const edrs = ref<EDR[]>([])
const selectedTransfer = ref<TransferProcess | null>(null)
const dataAddress = ref<EDRDataAddress | null>(null)
const searchKeyword = ref('')
const stateFilter = ref('')
let pollingInterval: number | null = null

const transferForm = ref({
  assetId: '',
  contractId: '',
  counterPartyAddress: '',
  connectorId: '',
  transferType: 'HttpData-PULL'
})

// Statistics
const statistics = computed(() => {
  return {
    total: transfers.value.length,
    started: transfers.value.filter(t => t.state === 'STARTED').length,
    inProgress: transfers.value.filter(t =>
      t.state.includes('ING') || !['STARTED', 'COMPLETED', 'TERMINATED'].includes(t.state)
    ).length,
    terminated: transfers.value.filter(t => t.state === 'TERMINATED').length
  }
})

// Filtered transfers
const filteredTransfers = computed(() => {
  let result = transfers.value

  // Filter by search keyword
  if (searchKeyword.value) {
    const keyword = searchKeyword.value.toLowerCase()
    result = result.filter(t =>
      t['@id']?.toLowerCase().includes(keyword) ||
      t.assetId?.toLowerCase().includes(keyword) ||
      t.contractId?.toLowerCase().includes(keyword)
    )
  }

  // Filter by state
  if (stateFilter.value) {
    if (stateFilter.value === 'IN_PROGRESS') {
      result = result.filter(t =>
        t.state.includes('ING') || !['STARTED', 'COMPLETED', 'TERMINATED'].includes(t.state)
      )
    } else {
      result = result.filter(t => t.state === stateFilter.value)
    }
  }

  return result
})

const loadTransfers = async () => {
  loading.value = true
  try {
    const result: any = await queryTransferProcesses({ limit: 100, sortOrder: 'DESC' })
    transfers.value = result
  } catch (error) {
    console.error('Failed to load transfers:', error)
  } finally {
    loading.value = false
  }
}

const loadEDRs = async () => {
  try {
    const result: any = await queryCachedEDRs({ limit: 100 })
    edrs.value = result
  } catch (error) {
    console.error('Failed to load EDRs:', error)
  }
}

const openInitiateDialog = () => {
  dialogVisible.value = true
  // Pre-fill from query params if available
  if (route.query.contractId) {
    transferForm.value.contractId = route.query.contractId as string
  }
  if (route.query.assetId) {
    transferForm.value.assetId = route.query.assetId as string
  }
  if (route.query.counterPartyAddress) {
    transferForm.value.counterPartyAddress = route.query.counterPartyAddress as string
  }
  if (route.query.connectorId) {
    transferForm.value.connectorId = route.query.connectorId as string
  }
}

const handleInitiateTransfer = async () => {
  if (!transferForm.value.contractId || !transferForm.value.assetId) {
    ElMessage.warning('Please fill Contract ID and Asset ID')
    return
  }

  if (!transferForm.value.counterPartyAddress || !transferForm.value.connectorId) {
    ElMessage.warning('Please fill Counter Party Address and Connector ID')
    return
  }

  submitting.value = true
  try {
    // Build transfer request according to MVD README section 7.4
    const transferRequest = {
      '@context': ['https://w3id.org/edc/connector/management/v0.0.1'],
      assetId: transferForm.value.assetId,
      counterPartyAddress: transferForm.value.counterPartyAddress,
      connectorId: transferForm.value.connectorId,
      contractId: transferForm.value.contractId,
      dataDestination: {
        type: 'HttpProxy'
      },
      protocol: 'dataspace-protocol-http',
      transferType: transferForm.value.transferType
    }

    await initiateTransfer(transferRequest)
    ElMessage.success('Transfer initiated successfully! Monitor status below.')
    dialogVisible.value = false
    await loadTransfers()
    await loadEDRs()
  } catch (error) {
    console.error('Failed to initiate transfer:', error)
    ElMessage.error('Failed to initiate transfer')
  } finally {
    submitting.value = false
  }
}

const viewDetails = (transfer: TransferProcess) => {
  selectedTransfer.value = transfer
  detailsVisible.value = true
}

const getEDR = async (transferId: string) => {
  try {
    await loadEDRs()
    const edr = edrs.value.find(e => e.transferProcessId === transferId)
    if (edr) {
      await getDataAddress(edr)
    } else {
      ElMessage.warning('EDR not found for this transfer. Please wait and try again.')
    }
  } catch (error) {
    console.error('Failed to get EDR:', error)
  }
}

const getDataAddress = async (edr: EDR) => {
  try {
    const result: any = await getEDRDataAddress(edr.transferProcessId)
    dataAddress.value = result
    dataAddressVisible.value = true
    ElMessage.success('EDR token retrieved successfully!')
  } catch (error) {
    console.error('Failed to get data address:', error)
    ElMessage.error('Failed to get EDR data address')
  }
}

// Navigate to Data Viewer with EDR data
const openDataViewer = () => {
  if (!dataAddress.value) return
  
  dataAddressVisible.value = false
  router.push({
    name: 'DataViewer',
    query: {
      endpoint: dataAddress.value.endpoint,
      token: dataAddress.value.authorization
    }
  })
}

const copyToClipboard = async (text: string) => {
  try {
    await navigator.clipboard.writeText(text)
    ElMessage.success('Copied to clipboard!')
  } catch (error) {
    ElMessage.error('Failed to copy to clipboard')
  }
}

const getStateType = (state: string) => {
  if (state === 'COMPLETED' || state === 'STARTED') return 'success'
  if (state === 'TERMINATED') return 'danger'
  if (state.includes('ING')) return 'warning'
  return 'info'
}

const getResultIcon = (state: string) => {
  if (state === 'STARTED' || state === 'COMPLETED') return SuccessFilled
  if (state === 'TERMINATED') return CircleCloseFilled
  if (state.includes('ING')) return Loading
  return InfoFilled
}

const truncateId = (id: string) => {
  if (!id) return '-'
  if (id.length <= 20) return id
  return `${id.substring(0, 10)}...${id.substring(id.length - 7)}`
}

const formatTimestamp = (timestamp: number) => {
  if (!timestamp) return '-'
  const date = new Date(timestamp)
  return date.toLocaleString('en-US', {
    year: 'numeric',
    month: 'short',
    day: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
    second: '2-digit'
  })
}

const startPolling = () => {
  pollingInterval = window.setInterval(() => {
    loadTransfers()
    loadEDRs()
  }, 5000)
}

const stopPolling = () => {
  if (pollingInterval) {
    clearInterval(pollingInterval)
    pollingInterval = null
  }
}

onMounted(() => {
  loadTransfers()
  loadEDRs()
  startPolling()

  // Auto-open dialog if coming from negotiations with query params
  if (route.query.contractId || route.query.assetId) {
    openInitiateDialog()
  }
})

onUnmounted(() => {
  stopPolling()
})
</script>

<style scoped>
.transfers-page {
  padding: 20px;
}

/* Statistics Cards */
.stats-row {
  margin-bottom: 20px;
}

.stat-card {
  cursor: pointer;
  transition: all 0.3s;
}

.stat-card:hover {
  transform: translateY(-5px);
  box-shadow: 0 4px 12px rgba(0, 0, 0, 0.15);
}

.stat-content {
  display: flex;
  align-items: center;
  gap: 20px;
}

.stat-info {
  flex: 1;
}

.stat-value {
  font-size: 32px;
  font-weight: bold;
  color: #303133;
  line-height: 1;
}

.stat-label {
  font-size: 14px;
  color: #909399;
  margin-top: 8px;
}

/* Table Card */
.table-card {
  margin-top: 20px;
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

/* Filters */
.filters {
  margin-bottom: 20px;
  display: flex;
  align-items: center;
}

/* Expand Content */
.expand-content {
  padding: 20px;
  background-color: #fafafa;
}

/* Details Dialog */
.transfer-details {
  max-height: 70vh;
  overflow-y: auto;
  padding-right: 10px;
}

.detail-section {
  margin-bottom: 20px;
}

.detail-section:last-child {
  margin-bottom: 0;
}

.section-header {
  display: flex;
  align-items: center;
  gap: 8px;
  font-weight: 600;
  font-size: 16px;
}

/* Token Display */
.token-display {
  margin-top: 15px;
}

.token-textarea :deep(.el-textarea__inner) {
  font-family: 'Monaco', 'Courier New', monospace;
  font-size: 12px;
  line-height: 1.5;
  background-color: #f5f7fa;
}

.code-block {
  background-color: #f5f7fa;
  padding: 12px;
  border-radius: 4px;
  font-family: 'Monaco', 'Courier New', monospace;
  font-size: 12px;
  line-height: 1.6;
  color: #303133;
  margin: 0;
  white-space: pre-wrap;
  word-break: break-all;
}

.json-content {
  background-color: #f5f7fa;
  padding: 12px;
  border-radius: 4px;
  overflow: auto;
  max-height: 400px;
  font-size: 12px;
  line-height: 1.5;
  color: #303133;
  border: 1px solid #e4e7ed;
  margin: 0;
}

/* Scrollbar styling */
.transfer-details::-webkit-scrollbar {
  width: 8px;
}

.transfer-details::-webkit-scrollbar-track {
  background: #f1f1f1;
  border-radius: 4px;
}

.transfer-details::-webkit-scrollbar-thumb {
  background: #888;
  border-radius: 4px;
}

.transfer-details::-webkit-scrollbar-thumb:hover {
  background: #555;
}

/* Result component styling */
:deep(.el-result) {
  padding: 20px 0;
}

:deep(.el-result__title) {
  font-size: 24px;
  font-weight: 600;
}

:deep(.el-result__subtitle) {
  font-size: 14px;
  color: #909399;
}

/* Collapse styling */
:deep(.el-collapse-item__header) {
  font-weight: 500;
  color: #606266;
}

:deep(.el-collapse-item__content) {
  padding: 15px 0;
}
</style>

