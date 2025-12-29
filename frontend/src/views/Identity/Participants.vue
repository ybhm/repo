<template>
  <div class="participants-page">
    <el-card>
      <template #header>
        <div class="card-header">
          <span>Participant Management</span>
          <el-button type="primary" @click="showCreateDialog">
            <el-icon><Plus /></el-icon>
            Create Participant
          </el-button>
        </div>
      </template>

      <el-table :data="participants" v-loading="loading" style="width: 100%">
        <el-table-column prop="participantId" label="Participant ID" width="300" />
        <el-table-column prop="did" label="DID" width="300" />
        <el-table-column prop="active" label="Status" width="120">
          <template #default="scope">
            <el-switch
              v-model="scope.row.active"
              @change="toggleParticipantState(scope.row)"
            />
          </template>
        </el-table-column>
        <el-table-column prop="roles" label="Roles" width="200">
          <template #default="scope">
            <el-tag
              v-for="role in scope.row.roles"
              :key="role"
              size="small"
              style="margin-right: 5px;"
            >
              {{ role }}
            </el-tag>
            <span v-if="!scope.row.roles || scope.row.roles.length === 0" class="text-secondary">
              No roles
            </span>
          </template>
        </el-table-column>
        <el-table-column label="Actions" width="300" fixed="right">
          <template #default="scope">
            <el-button size="small" @click="viewDetails(scope.row)">Details</el-button>
            <el-button size="small" @click="showRolesDialog(scope.row)">
              Edit Roles
            </el-button>
            <el-button
              size="small"
              type="danger"
              @click="deleteParticipant(scope.row)"
            >
              Delete
            </el-button>
          </template>
        </el-table-column>
      </el-table>
    </el-card>

    <el-dialog
      v-model="dialogVisible"
      :title="isEdit ? 'Edit Participant' : 'Create Participant'"
      width="60%"
    >
      <el-form :model="participantForm" label-width="150px">
        <el-form-item label="Participant ID" required>
          <el-input
            v-model="participantForm.participantId"
            :disabled="isEdit"
            placeholder="did:web:..."
          />
        </el-form-item>
        <el-form-item label="DID" required>
          <el-input v-model="participantForm.did" placeholder="did:web:..." />
        </el-form-item>
        <el-form-item label="Active">
          <el-switch v-model="participantForm.active" />
        </el-form-item>
        <el-form-item label="Key Algorithm" v-if="!isEdit">
          <el-select v-model="participantForm.keyAlgorithm">
            <el-option label="EdDSA (Ed25519)" value="EdDSA" />
            <el-option label="EC (secp256r1)" value="EC" />
          </el-select>
        </el-form-item>
        <el-form-item label="Key Curve" v-if="!isEdit && participantForm.keyAlgorithm">
          <el-select v-model="participantForm.keyCurve">
            <el-option
              v-if="participantForm.keyAlgorithm === 'EdDSA'"
              label="Ed25519"
              value="Ed25519"
            />
            <el-option
              v-if="participantForm.keyAlgorithm === 'EC'"
              label="secp256r1"
              value="secp256r1"
            />
          </el-select>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">Cancel</el-button>
        <el-button type="primary" @click="handleSaveParticipant" :loading="submitting">
          {{ isEdit ? 'Update' : 'Create' }}
        </el-button>
      </template>
    </el-dialog>

    <el-dialog v-model="rolesDialogVisible" title="Edit Participant Roles" width="40%">
      <el-select
        v-model="selectedRoles"
        multiple
        placeholder="Select roles"
        style="width: 100%"
      >
        <el-option label="Admin" value="admin" />
        <el-option label="User" value="user" />
        <el-option label="Viewer" value="viewer" />
        <el-option label="Super User" value="super-user" />
      </el-select>
      <template #footer>
        <el-button @click="rolesDialogVisible = false">Cancel</el-button>
        <el-button type="primary" @click="handleUpdateRoles">Update</el-button>
      </template>
    </el-dialog>

    <el-dialog v-model="detailsVisible" title="Participant Details" width="70%">
      <el-descriptions :column="2" border v-if="selectedParticipant">
        <el-descriptions-item label="Participant ID" :span="2">
          {{ selectedParticipant.participantId }}
        </el-descriptions-item>
        <el-descriptions-item label="DID" :span="2">
          {{ selectedParticipant.did }}
        </el-descriptions-item>
        <el-descriptions-item label="Status">
          <el-tag :type="selectedParticipant.active ? 'success' : 'danger'">
            {{ selectedParticipant.active ? 'Active' : 'Inactive' }}
          </el-tag>
        </el-descriptions-item>
      </el-descriptions>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { Plus } from '@element-plus/icons-vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import {
  getAllParticipants,
  createParticipant,
  updateParticipantRoles,
  setParticipantState,
  deleteParticipant as apiDeleteParticipant
} from '@/api/identity-hub'
import type { Participant } from '@/api/types/identity.types'

const loading = ref(false)
const submitting = ref(false)
const dialogVisible = ref(false)
const rolesDialogVisible = ref(false)
const detailsVisible = ref(false)
const isEdit = ref(false)
const participants = ref<Participant[]>([])
const selectedParticipant = ref<Participant | null>(null)
const selectedRoles = ref<string[]>([])

const participantForm = ref({
  participantId: '',
  did: '',
  active: true,
  roles: [] as string[],
  keyAlgorithm: 'EdDSA',
  keyCurve: 'Ed25519'
})

const loadParticipants = async () => {
  loading.value = true
  try {
    const result = await getAllParticipants()
    participants.value = result
  } catch (error) {
    console.error('Failed to load participants:', error)
  } finally {
    loading.value = false
  }
}

const showCreateDialog = () => {
  isEdit.value = false
  participantForm.value = {
    participantId: '',
    did: '',
    active: true,
    roles: [],
    keyAlgorithm: 'EdDSA',
    keyCurve: 'Ed25519'
  }
  dialogVisible.value = true
}

const handleSaveParticipant = async () => {
  if (!participantForm.value.participantId || !participantForm.value.did) {
    ElMessage.warning('Please fill all required fields')
    return
  }

  submitting.value = true
  try {
    const participantData: any = {
      participantId: participantForm.value.participantId,
      did: participantForm.value.did,
      active: participantForm.value.active,
      roles: participantForm.value.roles,
      serviceEndpoints: []
    }

    if (!isEdit.value) {
      participantData.key = {
        keyId: 'key-1',
        privateKeyAlias: `${participantForm.value.participantId}-alias`,
        keyGeneratorParams: {
          algorithm: participantForm.value.keyAlgorithm,
          curve: participantForm.value.keyCurve
        }
      }
    }

    await createParticipant(participantData)
    ElMessage.success(`Participant ${isEdit.value ? 'updated' : 'created'} successfully`)
    dialogVisible.value = false
    await loadParticipants()
  } catch (error) {
    console.error('Failed to save participant:', error)
    ElMessage.error(`Failed to ${isEdit.value ? 'update' : 'create'} participant`)
  } finally {
    submitting.value = false
  }
}

const showRolesDialog = (participant: Participant) => {
  selectedParticipant.value = participant
  selectedRoles.value = participant.roles || []
  rolesDialogVisible.value = true
}

const handleUpdateRoles = async () => {
  if (!selectedParticipant.value) return

  try {
    await updateParticipantRoles(selectedParticipant.value.participantId, selectedRoles.value)
    ElMessage.success('Roles updated successfully')
    rolesDialogVisible.value = false
    await loadParticipants()
  } catch (error) {
    console.error('Failed to update roles:', error)
    ElMessage.error('Failed to update roles')
  }
}

const toggleParticipantState = async (participant: Participant) => {
  try {
    await setParticipantState(participant.participantId, participant.active || false)
    ElMessage.success(`Participant ${participant.active ? 'activated' : 'deactivated'}`)
  } catch (error) {
    console.error('Failed to update participant state:', error)
    ElMessage.error('Failed to update participant state')
    participant.active = !participant.active
  }
}

const viewDetails = (participant: Participant) => {
  selectedParticipant.value = participant
  detailsVisible.value = true
}

const deleteParticipant = async (participant: Participant) => {
  try {
    await ElMessageBox.confirm(
      `Are you sure you want to delete participant "${participant.participantId}"?`,
      'Warning',
      { type: 'warning' }
    )
    await apiDeleteParticipant(participant.participantId)
    ElMessage.success('Participant deleted successfully')
    await loadParticipants()
  } catch (error) {
    if (error !== 'cancel') {
      console.error('Failed to delete participant:', error)
      ElMessage.error('Failed to delete participant')
    }
  }
}

onMounted(() => {
  loadParticipants()
})
</script>

<style scoped>
.participants-page {
  padding: 20px;
}

.card-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
}

.text-secondary {
  color: #909399;
}
</style>

