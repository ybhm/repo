<template>
  <div class="dashboard">
    <el-row :gutter="20">
      <el-col :span="6" v-for="(stat, index) in stats" :key="index">
        <el-card class="stat-card" shadow="hover">
          <div class="stat-content">
            <el-icon :size="40" :color="stat.color">
              <component :is="stat.icon" />
            </el-icon>
            <div class="stat-info">
              <div class="stat-value">{{ stat.value }}</div>
              <div class="stat-label">{{ stat.label }}</div>
            </div>
          </div>
        </el-card>
      </el-col>
    </el-row>

    <el-row :gutter="20" style="margin-top: 20px">
      <el-col :span="12">
        <el-card header="Recent Contract Negotiations">
          <el-table :data="recentNegotiations" style="width: 100%">
            <el-table-column prop="@id" label="ID" width="150" />
            <el-table-column prop="state" label="State">
              <template #default="scope">
                <el-tag :type="getStateType(scope.row.state)">
                  {{ scope.row.state }}
                </el-tag>
              </template>
            </el-table-column>
            <el-table-column prop="counterPartyId" label="Counter Party" />
          </el-table>
        </el-card>
      </el-col>

      <el-col :span="12">
        <el-card header="Recent Transfer Processes">
          <el-table :data="recentTransfers" style="width: 100%">
            <el-table-column prop="@id" label="ID" width="150" />
            <el-table-column prop="state" label="State">
              <template #default="scope">
                <el-tag :type="getStateType(scope.row.state)">
                  {{ scope.row.state }}
                </el-tag>
              </template>
            </el-table-column>
            <el-table-column prop="assetId" label="Asset ID" />
          </el-table>
        </el-card>
      </el-col>
    </el-row>

    <el-row :gutter="20" style="margin-top: 20px">
      <el-col :span="24">
        <el-card header="System Status">
          <el-descriptions :column="3" border>
            <el-descriptions-item label="Controlplane">
              <el-tag type="success">Online</el-tag>
            </el-descriptions-item>
            <el-descriptions-item label="Dataplane">
              <el-tag type="success">Online</el-tag>
            </el-descriptions-item>
            <el-descriptions-item label="Identity Hub">
              <el-tag type="success">Online</el-tag>
            </el-descriptions-item>
            <el-descriptions-item label="Catalog Server">
              <el-tag type="success">Online</el-tag>
            </el-descriptions-item>
            <el-descriptions-item label="Issuer Service">
              <el-tag type="success">Online</el-tag>
            </el-descriptions-item>
            <el-descriptions-item label="Last Updated">
              {{ new Date().toLocaleString() }}
            </el-descriptions-item>
          </el-descriptions>
        </el-card>
      </el-col>
    </el-row>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { Box, Document, Upload, User } from '@element-plus/icons-vue'
import { queryNegotiations, queryTransferProcesses, queryAssets } from '@/api/management'
import { getAllParticipants } from '@/api/identity-hub'

const stats = ref([
  { label: 'Assets', value: 0, icon: Box, color: '#409EFF' },
  { label: 'Negotiations', value: 0, icon: Document, color: '#67C23A' },
  { label: 'Transfers', value: 0, icon: Upload, color: '#E6A23C' },
  { label: 'Participants', value: 0, icon: User, color: '#F56C6C' }
])

const recentNegotiations = ref([])
const recentTransfers = ref([])

const loadDashboardData = async () => {
  try {
    const assets = await queryAssets({ limit: 100 })
    stats.value[0].value = assets.length

    const negotiations = await queryNegotiations({ limit: 10, sortOrder: 'DESC' })
    stats.value[1].value = negotiations.length
    recentNegotiations.value = negotiations.slice(0, 5)

    const transfers = await queryTransferProcesses({ limit: 10, sortOrder: 'DESC' })
    stats.value[2].value = transfers.length
    recentTransfers.value = transfers.slice(0, 5)

    const participants = await getAllParticipants()
    stats.value[3].value = participants.length
  } catch (error) {
    console.error('Failed to load dashboard data:', error)
  }
}

const getStateType = (state: string) => {
  if (state === 'FINALIZED' || state === 'COMPLETED' || state === 'STARTED') return 'success'
  if (state === 'TERMINATED' || state === 'FAILED') return 'danger'
  if (state.includes('ING')) return 'warning'
  return 'info'
}

onMounted(() => {
  loadDashboardData()
})
</script>

<style scoped>
.dashboard {
  padding: 20px;
}

.stat-card {
  cursor: pointer;
  transition: all 0.3s;
}

.stat-card:hover {
  transform: translateY(-5px);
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
}

.stat-label {
  font-size: 14px;
  color: #909399;
  margin-top: 5px;
}
</style>
