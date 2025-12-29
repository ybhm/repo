<template>
  <div class="negotiations-page">
    <!-- Statistics Cards -->
    <el-row :gutter="20" class="stats-row">
      <el-col :span="6">
        <el-card shadow="hover" class="stat-card">
          <div class="stat-content">
            <el-icon :size="40" color="#409EFF"><Document /></el-icon>
            <div class="stat-info">
              <div class="stat-value">{{ statistics.total }}</div>
              <div class="stat-label">Total Negotiations</div>
            </div>
          </div>
        </el-card>
      </el-col>
      <el-col :span="6">
        <el-card shadow="hover" class="stat-card">
          <div class="stat-content">
            <el-icon :size="40" color="#67C23A"><CircleCheck /></el-icon>
            <div class="stat-info">
              <div class="stat-value">{{ statistics.finalized }}</div>
              <div class="stat-label">Finalized</div>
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
            <span>Contract Negotiations</span>
            <el-tag size="small" style="margin-left: 10px">
              Auto-refresh: 5s
            </el-tag>
          </div>
          <div class="header-right">
            <el-button @click="loadNegotiations" :icon="Refresh" circle />
            <el-button type="primary" @click="openInitiateDialog">
              <el-icon><Plus /></el-icon>
              Initiate Negotiation
            </el-button>
          </div>
        </div>
      </template>

      <!-- Filters -->
      <div class="filters">
        <el-input
          v-model="searchKeyword"
          placeholder="Search by ID, Counter Party, or Agreement ID"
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
          <el-option label="Finalized" value="FINALIZED" />
          <el-option label="In Progress" value="IN_PROGRESS" />
          <el-option label="Terminated" value="TERMINATED" />
        </el-select>
      </div>

      <el-table :data="filteredNegotiations" v-loading="loading" style="width: 100%">
        <el-table-column type="expand">
          <template #default="props">
            <div class="expand-content">
              <el-descriptions :column="2" border size="small">
                <el-descriptions-item label="Negotiation ID" :span="2">
                  <el-tag>{{ props.row['@id'] }}</el-tag>
                  <el-button
                    size="small"
                    :icon="CopyDocument"
                    @click="copyToClipboard(props.row['@id'])"
                    text
                  />
                </el-descriptions-item>
                <el-descriptions-item label="Type">
                  {{ props.row['@type'] || 'ContractNegotiation' }}
                </el-descriptions-item>
                <el-descriptions-item label="Protocol">
                  {{ props.row.protocol }}
                </el-descriptions-item>
                <el-descriptions-item label="Counter Party ID" :span="2">
                  {{ props.row.counterPartyId }}
                </el-descriptions-item>
                <el-descriptions-item label="Counter Party Address" :span="2">
                  {{ props.row.counterPartyAddress }}
                </el-descriptions-item>
                <el-descriptions-item label="Created At" v-if="props.row.createdAt">
                  {{ formatTimestamp(props.row.createdAt) }}
                </el-descriptions-item>
                <el-descriptions-item label="State Timestamp" v-if="props.row.stateTimestamp">
                  {{ formatTimestamp(props.row.stateTimestamp) }}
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
        <el-table-column prop="@id" label="Negotiation ID" width="200" show-overflow-tooltip>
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
        <el-table-column prop="counterPartyId" label="Counter Party" width="250" show-overflow-tooltip />
        <el-table-column prop="contractAgreementId" label="Agreement ID" width="200" show-overflow-tooltip>
          <template #default="scope">
            <el-tag v-if="scope.row.contractAgreementId" type="success" size="small">
              {{ truncateId(scope.row.contractAgreementId) }}
            </el-tag>
            <span v-else style="color: #909399">-</span>
          </template>
        </el-table-column>
        <el-table-column label="Created" width="180">
          <template #default="scope">
            {{ formatTimestamp(scope.row.createdAt) }}
          </template>
        </el-table-column>
        <el-table-column label="Actions" width="220" fixed="right">
          <template #default="scope">
            <el-button size="small" @click="viewDetails(scope.row)" :icon="View">
              Details
            </el-button>
            <el-button
              v-if="scope.row.state === 'FINALIZED' && scope.row.contractAgreementId"
              size="small"
              type="primary"
              @click="initiateTransferWithAgreement(scope.row)"
              :icon="Upload"
            >
              Transfer
            </el-button>
          </template>
        </el-table-column>
      </el-table>
    </el-card>

    <el-dialog v-model="dialogVisible" title="Initiate Contract Negotiation" width="60%">
      <el-form :model="negotiationForm" label-width="150px">
        <el-form-item label="Counter Party ID" required>
          <el-input v-model="negotiationForm.counterPartyId" placeholder="did:web:..." />
        </el-form-item>
        <el-form-item label="Counter Party DSP" required>
          <el-input v-model="negotiationForm.counterPartyAddress" placeholder="http://..." />
        </el-form-item>
        <el-form-item label="Asset ID" required>
          <el-input v-model="negotiationForm.assetId" placeholder="asset-1" />
        </el-form-item>
        <el-form-item label="Policy ID" required>
          <el-input
            v-model="negotiationForm.policyId"
            placeholder="Base64 encoded policy ID from catalog"
            type="textarea"
            :rows="3"
          />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">Cancel</el-button>
        <el-button type="primary" @click="handleInitiateNegotiation" :loading="submitting">
          Initiate
        </el-button>
      </template>
    </el-dialog>

    <!-- Details Dialog -->
    <el-dialog
      v-model="detailsVisible"
      :title="`Negotiation Details - ${selectedNegotiation?.state || ''}`"
      width="70%"
      top="5vh"
    >
      <div v-if="selectedNegotiation" class="negotiation-details">
        <!-- Status Overview -->
        <el-card shadow="never" class="detail-section">
          <template #header>
            <div class="section-header">
              <el-icon><InfoFilled /></el-icon>
              <span>Status Overview</span>
            </div>
          </template>
          <el-result
            :icon="getResultIcon(selectedNegotiation.state)"
            :title="selectedNegotiation.state"
            :sub-title="`Negotiation ${selectedNegotiation['@id']}`"
          >
            <template #extra>
              <el-space>
                <el-tag :type="getStateType(selectedNegotiation.state)" size="large" effect="dark">
                  {{ selectedNegotiation.state }}
                </el-tag>
                <el-button
                  v-if="selectedNegotiation.state === 'FINALIZED' && selectedNegotiation.contractAgreementId"
                  type="primary"
                  @click="initiateTransferWithAgreement(selectedNegotiation)"
                  :icon="Upload"
                >
                  Initiate Transfer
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
              <span>Basic Information</span>
            </div>
          </template>
          <el-descriptions :column="2" border>
            <el-descriptions-item label="Negotiation ID" :span="2">
              <el-tag type="primary">{{ selectedNegotiation['@id'] }}</el-tag>
              <el-button
                size="small"
                :icon="CopyDocument"
                @click="copyToClipboard(selectedNegotiation['@id'])"
                text
              >
                Copy
              </el-button>
            </el-descriptions-item>
            <el-descriptions-item label="Type">
              {{ selectedNegotiation['@type'] || 'ContractNegotiation' }}
            </el-descriptions-item>
            <el-descriptions-item label="Protocol">
              <el-tag>{{ selectedNegotiation.protocol }}</el-tag>
            </el-descriptions-item>
            <el-descriptions-item label="Created At">
              {{ formatTimestamp(selectedNegotiation.createdAt) }}
            </el-descriptions-item>
            <el-descriptions-item label="State Timestamp" v-if="selectedNegotiation.stateTimestamp">
              {{ formatTimestamp(selectedNegotiation.stateTimestamp) }}
            </el-descriptions-item>
          </el-descriptions>
        </el-card>

        <!-- Counter Party Information -->
        <el-card shadow="never" class="detail-section">
          <template #header>
            <div class="section-header">
              <el-icon><User /></el-icon>
              <span>Counter Party Information</span>
            </div>
          </template>
          <el-descriptions :column="1" border>
            <el-descriptions-item label="Counter Party ID">
              {{ selectedNegotiation.counterPartyId }}
            </el-descriptions-item>
            <el-descriptions-item label="Counter Party Address">
              <el-link :href="selectedNegotiation.counterPartyAddress" type="primary" target="_blank">
                {{ selectedNegotiation.counterPartyAddress }}
              </el-link>
            </el-descriptions-item>
          </el-descriptions>
        </el-card>

        <!-- Contract Agreement -->
        <el-card
          shadow="never"
          class="detail-section"
          v-if="selectedNegotiation.contractAgreementId"
        >
          <template #header>
            <div class="section-header">
              <el-icon><Checked /></el-icon>
              <span>Contract Agreement</span>
            </div>
          </template>
          <el-descriptions :column="1" border>
            <el-descriptions-item label="Agreement ID">
              <el-tag type="success" size="large">
                {{ selectedNegotiation.contractAgreementId }}
              </el-tag>
              <el-button
                size="small"
                :icon="CopyDocument"
                @click="copyToClipboard(selectedNegotiation.contractAgreementId)"
                text
              >
                Copy
              </el-button>
            </el-descriptions-item>
          </el-descriptions>
          <el-alert
            type="success"
            :closable="false"
            style="margin-top: 15px"
          >
            <template #title>
              Contract negotiation completed successfully! You can now initiate a data transfer using this agreement.
            </template>
          </el-alert>
        </el-card>

        <!-- Error Details -->
        <el-card
          shadow="never"
          class="detail-section"
          v-if="selectedNegotiation.errorDetail"
        >
          <template #header>
            <div class="section-header">
              <el-icon><WarningFilled /></el-icon>
              <span>Error Details</span>
            </div>
          </template>
          <el-alert type="error" :closable="false">
            {{ selectedNegotiation.errorDetail }}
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
                @click="copyToClipboard(JSON.stringify(selectedNegotiation, null, 2))"
                style="margin-left: auto"
              >
                Copy All
              </el-button>
            </div>
          </template>
          <el-collapse>
            <el-collapse-item title="View Raw JSON Data" name="1">
              <pre class="json-content">{{ JSON.stringify(selectedNegotiation, null, 2) }}</pre>
            </el-collapse-item>
          </el-collapse>
        </el-card>
      </div>

      <template #footer>
        <el-button @click="detailsVisible = false">Close</el-button>
        <el-button
          v-if="selectedNegotiation?.state === 'FINALIZED' && selectedNegotiation?.contractAgreementId"
          type="primary"
          @click="initiateTransferWithAgreement(selectedNegotiation)"
        >
          Initiate Transfer
        </el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted, onUnmounted } from 'vue'
import {
  Plus, Refresh, Search, Document, CircleCheck, Clock, CircleClose,
  List, View, Upload, InfoFilled, User, Checked, WarningFilled,
  Tickets, CopyDocument, SuccessFilled, CircleCloseFilled, Loading
} from '@element-plus/icons-vue'
import { ElMessage } from 'element-plus'
import { useRouter, useRoute } from 'vue-router'
import { queryNegotiations, initiateNegotiation } from '@/api/management'
import type { ContractNegotiation } from '@/api/types/management.types'

const router = useRouter()
const route = useRoute()
const loading = ref(false)
const submitting = ref(false)
const dialogVisible = ref(false)
const detailsVisible = ref(false)
const negotiations = ref<ContractNegotiation[]>([])
const selectedNegotiation = ref<ContractNegotiation | null>(null)
const searchKeyword = ref('')
const stateFilter = ref('')
let pollingInterval: number | null = null

const negotiationForm = ref({
  counterPartyId: import.meta.env.VITE_PROVIDER_ID || '',
  counterPartyAddress: import.meta.env.VITE_PROVIDER_DSP_URL || '',
  assetId: '',
  policyId: ''
})

// Statistics
const statistics = computed(() => {
  return {
    total: negotiations.value.length,
    finalized: negotiations.value.filter(n => n.state === 'FINALIZED').length,
    inProgress: negotiations.value.filter(n =>
      n.state.includes('ING') || !['FINALIZED', 'TERMINATED'].includes(n.state)
    ).length,
    terminated: negotiations.value.filter(n => n.state === 'TERMINATED').length
  }
})

// Filtered negotiations
const filteredNegotiations = computed(() => {
  let result = negotiations.value

  // Filter by search keyword
  if (searchKeyword.value) {
    const keyword = searchKeyword.value.toLowerCase()
    result = result.filter(n =>
      n['@id']?.toLowerCase().includes(keyword) ||
      n.counterPartyId?.toLowerCase().includes(keyword) ||
      n.contractAgreementId?.toLowerCase().includes(keyword)
    )
  }

  // Filter by state
  if (stateFilter.value) {
    if (stateFilter.value === 'IN_PROGRESS') {
      result = result.filter(n =>
        n.state.includes('ING') || !['FINALIZED', 'TERMINATED'].includes(n.state)
      )
    } else {
      result = result.filter(n => n.state === stateFilter.value)
    }
  }

  return result
})

const loadNegotiations = async () => {
  loading.value = true
  try {
    const result: any = await queryNegotiations({ limit: 100, sortOrder: 'DESC' })
    negotiations.value = result
  } catch (error) {
    console.error('Failed to load negotiations:', error)
  } finally {
    loading.value = false
  }
}

const handleInitiateNegotiation = async () => {
  if (!negotiationForm.value.policyId || !negotiationForm.value.assetId) {
    ElMessage.warning('Please fill all required fields')
    return
  }

  submitting.value = true
  try {
    // Build the contract request according to MVD README section 7.2
    const contractRequest = {
      '@context': ['https://w3id.org/edc/connector/management/v0.0.1'],
      '@type': 'ContractRequest',
      counterPartyAddress: negotiationForm.value.counterPartyAddress,
      counterPartyId: negotiationForm.value.counterPartyId,
      protocol: 'dataspace-protocol-http',
      policy: {
        '@type': 'Offer',
        '@id': negotiationForm.value.policyId,
        assigner: negotiationForm.value.counterPartyId,
        target: negotiationForm.value.assetId,
        permission: [],
        prohibition: [],
        obligation: {
          action: 'use',
          constraint: {
            leftOperand: 'DataAccess.level',
            operator: 'eq',
            rightOperand: 'processing'
          }
        }
      },
      callbackAddresses: []
    }

    await initiateNegotiation(contractRequest)
    ElMessage.success('Contract negotiation initiated successfully')
    dialogVisible.value = false
    await loadNegotiations()
  } catch (error) {
    console.error('Failed to initiate negotiation:', error)
    ElMessage.error('Failed to initiate negotiation')
  } finally {
    submitting.value = false
  }
}

const openInitiateDialog = () => {
  dialogVisible.value = true
  // Pre-fill from query params if available
  if (route.query.policyId) {
    negotiationForm.value.policyId = route.query.policyId as string
  }
  if (route.query.assetId) {
    negotiationForm.value.assetId = route.query.assetId as string
  }
  if (route.query.counterPartyAddress) {
    negotiationForm.value.counterPartyAddress = route.query.counterPartyAddress as string
  }
}

const viewDetails = (negotiation: ContractNegotiation) => {
  selectedNegotiation.value = negotiation
  detailsVisible.value = true
}

const initiateTransferWithAgreement = (negotiation: ContractNegotiation) => {
  detailsVisible.value = false
  router.push({
    name: 'Transfers',
    query: {
      contractId: negotiation.contractAgreementId,
      assetId: route.query.assetId || '',
      counterPartyAddress: negotiation.counterPartyAddress,
      connectorId: negotiation.counterPartyId
    }
  })
}

const getStateType = (state: string) => {
  if (state === 'FINALIZED') return 'success'
  if (state === 'TERMINATED') return 'danger'
  if (state.includes('ING')) return 'warning'
  return 'info'
}

const getResultIcon = (state: string) => {
  if (state === 'FINALIZED') return SuccessFilled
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

const copyToClipboard = async (text: string) => {
  try {
    await navigator.clipboard.writeText(text)
    ElMessage.success('Copied to clipboard!')
  } catch (error) {
    ElMessage.error('Failed to copy to clipboard')
  }
}

const startPolling = () => {
  pollingInterval = window.setInterval(() => {
    loadNegotiations()
  }, 5000)
}

const stopPolling = () => {
  if (pollingInterval) {
    clearInterval(pollingInterval)
    pollingInterval = null
  }
}

onMounted(() => {
  loadNegotiations()
  startPolling()

  // Auto-open dialog if coming from catalog with query params
  if (route.query.policyId || route.query.assetId) {
    openInitiateDialog()
  }
})

onUnmounted(() => {
  stopPolling()
})
</script>

<style scoped>
.negotiations-page {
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
.negotiation-details {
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
.negotiation-details::-webkit-scrollbar {
  width: 8px;
}

.negotiation-details::-webkit-scrollbar-track {
  background: #f1f1f1;
  border-radius: 4px;
}

.negotiation-details::-webkit-scrollbar-thumb {
  background: #888;
  border-radius: 4px;
}

.negotiation-details::-webkit-scrollbar-thumb:hover {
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

