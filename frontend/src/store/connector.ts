import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import type { Asset, PolicyDefinition, ContractDefinition } from '@/api/types/management.types'

export const useConnectorStore = defineStore('connector', () => {
  const assets = ref<Asset[]>([])
  const policies = ref<PolicyDefinition[]>([])
  const contractDefinitions = ref<ContractDefinition[]>([])
  const loading = ref(false)

  const assetCount = computed(() => assets.value.length)
  const policyCount = computed(() => policies.value.length)

  const setAssets = (newAssets: Asset[]) => {
    assets.value = newAssets
  }

  const setPolicies = (newPolicies: PolicyDefinition[]) => {
    policies.value = newPolicies
  }

  const setContractDefinitions = (newDefs: ContractDefinition[]) => {
    contractDefinitions.value = newDefs
  }

  const findAssetById = (id: string) => {
    return assets.value.find(asset => asset['@id'] === id)
  }

  return {
    assets,
    policies,
    contractDefinitions,
    loading,
    assetCount,
    policyCount,
    setAssets,
    setPolicies,
    setContractDefinitions,
    findAssetById
  }
})

