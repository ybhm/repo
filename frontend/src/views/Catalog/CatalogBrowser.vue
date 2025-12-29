<template>
  <div class="catalog-browser">
    <el-card>
      <template #header>
        <div class="card-header">
          <span>Catalog Browser</span>
          <el-button type="primary" @click="loadCatalog">
            <el-icon><Refresh /></el-icon>
            Refresh Catalog
          </el-button>
        </div>
      </template>

      <el-form :inline="true" :model="searchForm" class="search-form">
        <el-form-item label="Search">
          <el-input v-model="searchForm.keyword" placeholder="Search assets" clearable />
        </el-form-item>
        <el-form-item>
          <el-button type="primary" @click="handleSearch">
            <el-icon><Search /></el-icon>
            Search
          </el-button>
        </el-form-item>
      </el-form>

      <el-table 
        :data="filteredCatalog" 
        style="width: 100%" 
        v-loading="loading"
        :default-sort="{ prop: '@id', order: 'ascending' }"
      >
        <el-table-column prop="@id" label="Asset ID" width="180" show-overflow-tooltip />
        <el-table-column label="Description" min-width="350" show-overflow-tooltip>
          <template #default="scope">
            {{ scope.row.description || scope.row['dct:description'] || scope.row.properties?.description || '-' }}
          </template>
        </el-table-column>
        <el-table-column label="Access Level" width="130">
          <template #default="scope">
            <el-tag 
              v-if="scope.row['odrl:hasPolicy']?.['odrl:obligation']"
              :type="getAccessLevelType(scope.row['odrl:hasPolicy']['odrl:obligation'])"
              size="small"
            >
              {{ getAccessLevel(scope.row['odrl:hasPolicy']['odrl:obligation']) }}
            </el-tag>
            <el-tag 
              v-else-if="scope.row['odrl:hasPolicy']?.['odrl:permission']"
              type="success"
              size="small"
            >
              Basic
            </el-tag>
            <span v-else style="color: #909399">-</span>
          </template>
        </el-table-column>
        <el-table-column label="Policy" width="80" align="center">
          <template #default="scope">
            <el-icon v-if="scope.row['odrl:hasPolicy']" color="#67C23A" :size="20">
              <Check />
            </el-icon>
            <el-icon v-else color="#909399" :size="20">
              <Close />
            </el-icon>
          </template>
        </el-table-column>
        <el-table-column label="Endpoint" width="120" show-overflow-tooltip>
          <template #default="scope">
            <el-tag size="small" v-if="scope.row['dcat:service']?.['dcat:endpointURL']">
              {{ getEndpointPort(scope.row['dcat:service']['dcat:endpointURL']) }}
            </el-tag>
            <span v-else style="color: #909399">-</span>
          </template>
        </el-table-column>
        <el-table-column label="Actions" width="240" fixed="right">
          <template #default="scope">
            <el-button size="small" @click="viewDetails(scope.row)" :icon="View">
              Details
            </el-button>
            <el-button 
              size="small" 
              type="primary" 
              @click="negotiate(scope.row)"
              :disabled="!scope.row['odrl:hasPolicy']"
              :icon="Document"
            >
              Negotiate
            </el-button>
          </template>
        </el-table-column>
      </el-table>
    </el-card>

    <el-dialog 
      v-model="detailsVisible" 
      :title="`Asset Details - ${selectedAsset?.['@id'] || ''}`" 
      width="70%"
      top="5vh"
    >
      <div v-if="selectedAsset" class="asset-details">
        <!-- Basic Information -->
        <el-card shadow="never" class="detail-section">
          <template #header>
            <div class="section-header">
              <el-icon><InfoFilled /></el-icon>
              <span>Basic Information</span>
            </div>
          </template>
          <el-descriptions :column="2" border>
            <el-descriptions-item label="Asset ID" :span="2">
              <el-tag type="primary" size="large">{{ selectedAsset['@id'] }}</el-tag>
            </el-descriptions-item>
            <el-descriptions-item label="Type">
              {{ selectedAsset['@type'] || 'dcat:Dataset' }}
            </el-descriptions-item>
            <el-descriptions-item label="Asset Type">
              <el-tag v-if="selectedAsset.properties?.isCatalog === 'true'" type="warning">
                Catalog Asset
              </el-tag>
              <el-tag v-else type="success">Data Asset</el-tag>
            </el-descriptions-item>
            <el-descriptions-item label="Description" :span="2">
              {{ selectedAsset.description || selectedAsset.properties?.description || 'No description available' }}
            </el-descriptions-item>
          </el-descriptions>
        </el-card>

        <!-- Properties -->
        <el-card shadow="never" class="detail-section" v-if="selectedAsset.properties">
          <template #header>
            <div class="section-header">
              <el-icon><Setting /></el-icon>
              <span>Properties</span>
            </div>
          </template>
          <el-descriptions :column="2" border>
            <el-descriptions-item 
              v-for="(value, key) in selectedAsset.properties" 
              :key="key"
              :label="key"
              :span="isLongValue(value) ? 2 : 1"
            >
              <span v-if="typeof value === 'boolean'">
                <el-tag :type="value ? 'success' : 'info'">{{ value }}</el-tag>
              </span>
              <span v-else-if="typeof value === 'object'">
                <pre class="json-content">{{ JSON.stringify(value, null, 2) }}</pre>
              </span>
              <span v-else>{{ value }}</span>
            </el-descriptions-item>
          </el-descriptions>
        </el-card>

        <!-- Access Policy -->
        <el-card shadow="never" class="detail-section" v-if="selectedAsset['odrl:hasPolicy']">
          <template #header>
            <div class="section-header">
              <el-icon><Lock /></el-icon>
              <span>Access Policy</span>
            </div>
          </template>
          <el-descriptions :column="1" border>
            <el-descriptions-item label="Policy ID">
              <el-tag type="warning" size="large">
                {{ selectedAsset['odrl:hasPolicy']['@id'] }}
              </el-tag>
              <el-button 
                size="small" 
                :icon="CopyDocument" 
                @click="copyToClipboard(selectedAsset['odrl:hasPolicy']['@id'])"
                style="margin-left: 10px"
              >
                Copy
              </el-button>
            </el-descriptions-item>
            <el-descriptions-item label="Policy Type">
              {{ selectedAsset['odrl:hasPolicy']['@type'] || 'odrl:Offer' }}
            </el-descriptions-item>
          </el-descriptions>

          <!-- Permissions -->
          <div v-if="selectedAsset['odrl:hasPolicy']['odrl:permission']" class="policy-section">
            <h4>Permissions</h4>
            <el-table 
              :data="Array.isArray(selectedAsset['odrl:hasPolicy']['odrl:permission']) 
                ? selectedAsset['odrl:hasPolicy']['odrl:permission'] 
                : [selectedAsset['odrl:hasPolicy']['odrl:permission']]"
              border
            >
              <el-table-column label="Action" prop="odrl:action" width="150">
                <template #default="scope">
                  <el-tag type="success">{{ getActionValue(scope.row['odrl:action']) }}</el-tag>
                </template>
              </el-table-column>
              <el-table-column label="Constraint">
                <template #default="scope">
                  <div v-if="scope.row['odrl:constraint']">
                    <el-tag>{{ getConstraintValue(scope.row['odrl:constraint']['odrl:leftOperand']) }}</el-tag>
                    <span style="margin: 0 5px">{{ getConstraintValue(scope.row['odrl:constraint']['odrl:operator']) }}</span>
                    <el-tag type="info">{{ scope.row['odrl:constraint']['odrl:rightOperand'] }}</el-tag>
                  </div>
                  <span v-else>No constraints</span>
                </template>
              </el-table-column>
            </el-table>
          </div>

          <!-- Prohibitions -->
          <div v-if="selectedAsset['odrl:hasPolicy']['odrl:prohibition'] && selectedAsset['odrl:hasPolicy']['odrl:prohibition'].length > 0" class="policy-section">
            <h4>Prohibitions</h4>
            <el-table 
              :data="Array.isArray(selectedAsset['odrl:hasPolicy']['odrl:prohibition']) 
                ? selectedAsset['odrl:hasPolicy']['odrl:prohibition'] 
                : [selectedAsset['odrl:hasPolicy']['odrl:prohibition']]"
              border
            >
              <el-table-column label="Action" prop="odrl:action" width="150">
                <template #default="scope">
                  <el-tag type="danger">{{ getActionValue(scope.row['odrl:action']) }}</el-tag>
                </template>
              </el-table-column>
              <el-table-column label="Constraint">
                <template #default="scope">
                  <div v-if="scope.row['odrl:constraint']">
                    <el-tag>{{ getConstraintValue(scope.row['odrl:constraint']['odrl:leftOperand']) }}</el-tag>
                    <span style="margin: 0 5px">{{ getConstraintValue(scope.row['odrl:constraint']['odrl:operator']) }}</span>
                    <el-tag type="info">{{ scope.row['odrl:constraint']['odrl:rightOperand'] }}</el-tag>
                  </div>
                </template>
              </el-table-column>
            </el-table>
          </div>

          <!-- Obligations -->
          <div v-if="selectedAsset['odrl:hasPolicy']['odrl:obligation']" class="policy-section">
            <h4>Obligations</h4>
            <el-table 
              :data="Array.isArray(selectedAsset['odrl:hasPolicy']['odrl:obligation']) 
                ? selectedAsset['odrl:hasPolicy']['odrl:obligation'] 
                : [selectedAsset['odrl:hasPolicy']['odrl:obligation']]"
              border
            >
              <el-table-column label="Action" prop="odrl:action" width="150">
                <template #default="scope">
                  <el-tag type="warning">{{ getActionValue(scope.row['odrl:action']) }}</el-tag>
                </template>
              </el-table-column>
              <el-table-column label="Constraint">
                <template #default="scope">
                  <div v-if="scope.row['odrl:constraint']">
                    <el-tag>{{ getConstraintValue(scope.row['odrl:constraint']['odrl:leftOperand']) }}</el-tag>
                    <span style="margin: 0 5px">{{ getConstraintValue(scope.row['odrl:constraint']['odrl:operator']) }}</span>
                    <el-tag type="info">{{ scope.row['odrl:constraint']['odrl:rightOperand'] }}</el-tag>
                  </div>
                </template>
              </el-table-column>
            </el-table>
          </div>
        </el-card>

        <!-- Distribution Information -->
        <el-card shadow="never" class="detail-section" v-if="selectedAsset['dcat:distribution']">
          <template #header>
            <div class="section-header">
              <el-icon><Connection /></el-icon>
              <span>Distribution</span>
            </div>
          </template>
          <div v-for="(dist, index) in (Array.isArray(selectedAsset['dcat:distribution']) ? selectedAsset['dcat:distribution'] : [selectedAsset['dcat:distribution']])" :key="index">
            <el-descriptions :column="2" border style="margin-bottom: 10px">
              <el-descriptions-item label="Format" v-if="dist['dcat:format']">
                {{ getDistributionValue(dist['dcat:format']) }}
              </el-descriptions-item>
              <el-descriptions-item label="Access Service" v-if="dist['dcat:accessService']">
                {{ dist['dcat:accessService'] }}
              </el-descriptions-item>
            </el-descriptions>
          </div>
        </el-card>

        <!-- Service Information -->
        <el-card shadow="never" class="detail-section" v-if="selectedAsset['dcat:service']">
          <template #header>
            <div class="section-header">
              <el-icon><Link /></el-icon>
              <span>Service Endpoint</span>
            </div>
          </template>
          <el-descriptions :column="1" border>
            <el-descriptions-item label="Service ID" v-if="selectedAsset['dcat:service']['@id']">
              {{ selectedAsset['dcat:service']['@id'] }}
            </el-descriptions-item>
            <el-descriptions-item label="Endpoint URL" v-if="selectedAsset['dcat:service']['dcat:endpointUrl']">
              <el-link :href="selectedAsset['dcat:service']['dcat:endpointUrl']" type="primary" target="_blank">
                {{ selectedAsset['dcat:service']['dcat:endpointUrl'] }}
              </el-link>
            </el-descriptions-item>
            <el-descriptions-item label="Endpoint Description" v-if="selectedAsset['dcat:service']['dcat:endpointDescription']">
              {{ selectedAsset['dcat:service']['dcat:endpointDescription'] }}
            </el-descriptions-item>
          </el-descriptions>
        </el-card>

        <!-- Raw JSON (Expandable) -->
        <el-card shadow="never" class="detail-section">
          <template #header>
            <div class="section-header">
              <el-icon><Document /></el-icon>
              <span>Raw JSON</span>
              <el-button 
                size="small" 
                :icon="CopyDocument" 
                @click="copyToClipboard(JSON.stringify(selectedAsset, null, 2))"
                style="margin-left: auto"
              >
                Copy All
              </el-button>
            </div>
          </template>
          <el-collapse>
            <el-collapse-item title="View Raw JSON Data" name="1">
              <pre class="json-content">{{ JSON.stringify(selectedAsset, null, 2) }}</pre>
            </el-collapse-item>
          </el-collapse>
        </el-card>
      </div>

      <template #footer>
        <el-button @click="detailsVisible = false">Close</el-button>
        <el-button type="primary" @click="negotiate(selectedAsset)">
          Start Negotiation
        </el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { 
  Refresh, Search, InfoFilled, Setting, Lock, 
  Connection, Link, Document, CopyDocument, Check, Close, View
} from '@element-plus/icons-vue'
import { ElMessage } from 'element-plus'
import { queryCachedCatalog } from '@/api/catalog'
import { useRouter } from 'vue-router'

const router = useRouter()
const loading = ref(false)
const catalogData = ref<any[]>([])
const selectedAsset = ref<any>(null)
const detailsVisible = ref(false)
const searchForm = ref({
  keyword: ''
})

const filteredCatalog = computed(() => {
  if (!searchForm.value.keyword) return catalogData.value
  return catalogData.value.filter((item: any) =>
    JSON.stringify(item).toLowerCase().includes(searchForm.value.keyword.toLowerCase())
  )
})

const loadCatalog = async () => {
  loading.value = true
  try {
    // Use the cached catalog API endpoint
    const result: any = await queryCachedCatalog({ limit: 1000 })

    // Extract datasets from the cached catalog response
    // Response is an array of catalog objects
    let allDatasets: any[] = []
    
    if (Array.isArray(result)) {
      // Iterate through each catalog in the response array
      for (const catalog of result) {
        // Extract root-level dataset (if exists)
        if (catalog['dcat:dataset']) {
          const rootDataset = catalog['dcat:dataset']
          const rootArray = Array.isArray(rootDataset) ? rootDataset : [rootDataset]
          
          // Add each dataset with its service endpoint for negotiation
          rootArray.forEach((dataset: any) => {
            if (dataset.isCatalog !== 'true' && dataset.properties?.isCatalog !== 'true') {
              // Attach the service endpoint from the parent catalog
              dataset['dcat:service'] = catalog['dcat:service']
              allDatasets.push(dataset)
            }
          })
        }

        // Extract datasets from nested dcat:catalog array
        if (catalog['dcat:catalog'] && Array.isArray(catalog['dcat:catalog'])) {
          for (const nestedCatalog of catalog['dcat:catalog']) {
            if (nestedCatalog['dcat:dataset']) {
              const nestedDatasets = nestedCatalog['dcat:dataset']
              const nestedArray = Array.isArray(nestedDatasets) ? nestedDatasets : [nestedDatasets]
              
              // Add each dataset with the nested catalog's service endpoint
              nestedArray.forEach((dataset: any) => {
                // Attach the service endpoint from the nested catalog
                dataset['dcat:service'] = nestedCatalog['dcat:service']
                allDatasets.push(dataset)
              })
            }
          }
        }
      }
    }

    if (allDatasets.length > 0) {
      catalogData.value = allDatasets
      ElMessage.success(`Loaded ${allDatasets.length} assets from federated catalog`)
    } else {
      ElMessage.warning('No assets found in catalog')
      catalogData.value = []
      console.log('Catalog response structure:', result)
    }
  } catch (error) {
    console.error('Failed to load catalog:', error)
    ElMessage.error('Failed to load catalog. Make sure backend is running and seeded.')
  } finally {
    loading.value = false
  }
}

const handleSearch = () => {}

const viewDetails = (asset: any) => {
  selectedAsset.value = asset
  detailsVisible.value = true
}

const negotiate = (asset: any) => {
  detailsVisible.value = false
  
  // Extract the correct DSP endpoint from the asset's dcat:service
  let counterPartyAddress = import.meta.env.VITE_PROVIDER_DSP_URL || 'http://localhost:8092/api/dsp'
  
  if (asset['dcat:service'] && asset['dcat:service']['dcat:endpointUrl']) {
    counterPartyAddress = asset['dcat:service']['dcat:endpointUrl']
  } else if (asset['dcat:service'] && asset['dcat:service']['dcat:endpointURL']) {
    counterPartyAddress = asset['dcat:service']['dcat:endpointURL']
  }
  
  router.push({
    name: 'Contracts',
    query: {
      assetId: asset['@id'],
      policyId: asset['odrl:hasPolicy']?.['@id'],
      counterPartyAddress: counterPartyAddress
    }
  })
}

// Helper function to check if value is long
const isLongValue = (value: any): boolean => {
  if (typeof value === 'object') return true
  const strValue = String(value)
  return strValue.length > 50
}

// Helper function to extract action value
const getActionValue = (action: any): string => {
  if (typeof action === 'string') return action
  if (action?.['@id']) return action['@id'].replace('odrl:', '')
  return 'use'
}

// Helper function to extract constraint value
const getConstraintValue = (value: any): string => {
  if (typeof value === 'string') return value
  if (value?.['@id']) return value['@id'].replace('odrl:', '')
  return String(value)
}

// Helper function to extract distribution value
const getDistributionValue = (value: any): string => {
  if (typeof value === 'string') return value
  if (value?.['@id']) return value['@id']
  return JSON.stringify(value)
}

// Copy to clipboard function
const copyToClipboard = async (text: string) => {
  try {
    await navigator.clipboard.writeText(text)
    ElMessage.success('Copied to clipboard!')
  } catch (error) {
    ElMessage.error('Failed to copy to clipboard')
  }
}

// Get access level from policy obligation
const getAccessLevel = (obligation: any): string => {
  if (!obligation) return 'None'
  
  const obl = Array.isArray(obligation) ? obligation[0] : obligation
  const constraint = obl?.['odrl:constraint']
  
  if (constraint?.['odrl:leftOperand']?.['@id'] === 'DataAccess.level' ||
      constraint?.['odrl:leftOperand'] === 'DataAccess.level') {
    return constraint?.['odrl:rightOperand'] || 'Unknown'
  }
  
  return 'Custom'
}

// Get tag type for access level
const getAccessLevelType = (obligation: any): string => {
  const level = getAccessLevel(obligation)
  if (level === 'processing') return 'success'
  if (level === 'sensitive') return 'danger'
  if (level === 'Custom') return 'warning'
  return 'info'
}

// Extract port from endpoint URL for display
const getEndpointPort = (url: string): string => {
  try {
    const match = url.match(/:(\d+)\//)
    if (match) {
      const port = match[1]
      if (port === '8192') return 'QNA'
      if (port === '8292') return 'MFG'
      return `Port ${port}`
    }
    return 'Unknown'
  } catch {
    return 'Unknown'
  }
}

onMounted(() => {
  loadCatalog()
})
</script>

<style scoped>
.catalog-browser {
  padding: 20px;
}

.card-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
}

.search-form {
  margin-bottom: 20px;
}

.asset-details {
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

.policy-section {
  margin-top: 15px;
  padding: 15px;
  background-color: #f9fafb;
  border-radius: 4px;
}

.policy-section h4 {
  margin: 0 0 10px 0;
  color: #606266;
  font-size: 14px;
  font-weight: 600;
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

pre {
  background-color: #f5f7fa;
  padding: 10px;
  border-radius: 4px;
  overflow: auto;
  max-height: 300px;
}

/* Scrollbar styling */
.asset-details::-webkit-scrollbar {
  width: 8px;
}

.asset-details::-webkit-scrollbar-track {
  background: #f1f1f1;
  border-radius: 4px;
}

.asset-details::-webkit-scrollbar-thumb {
  background: #888;
  border-radius: 4px;
}

.asset-details::-webkit-scrollbar-thumb:hover {
  background: #555;
}

/* Table styling within policy sections */
.policy-section :deep(.el-table) {
  font-size: 13px;
}

.policy-section :deep(.el-table th) {
  background-color: #fafafa;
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

