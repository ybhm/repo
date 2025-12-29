import request from '@/utils/request'
import type {
  Asset, PolicyDefinition, ContractDefinition, CatalogRequest,
  ContractRequest, ContractNegotiation, TransferRequest,
  TransferProcess, QuerySpec, EDR, EDRDataAddress
} from './types/management.types'

const BASE_URL = import.meta.env.VITE_MANAGEMENT_API_URL

// Assets
export const createAsset = (data: Asset) => {
  return request.post(`${BASE_URL}/assets`, data)
}

export const queryAssets = (querySpec: QuerySpec = {}) => {
  const payload = {
    '@context': { '@vocab': 'https://w3id.org/edc/v0.0.1/ns/' },
    '@type': 'QuerySpec',
    ...querySpec
  }
  return request.post<Asset[]>(`${BASE_URL}/assets/request`, payload)
}

export const getAsset = (id: string) => {
  return request.get<Asset>(`${BASE_URL}/assets/${id}`)
}

export const deleteAsset = (id: string) => {
  return request.delete(`${BASE_URL}/assets/${id}`)
}

// Policies
export const createPolicyDefinition = (data: PolicyDefinition) => {
  return request.post(`${BASE_URL}/policydefinitions`, data)
}

export const queryPolicyDefinitions = (querySpec: QuerySpec = {}) => {
  const payload = {
    '@context': { '@vocab': 'https://w3id.org/edc/v0.0.1/ns/' },
    '@type': 'QuerySpec',
    ...querySpec
  }
  return request.post<PolicyDefinition[]>(`${BASE_URL}/policydefinitions/request`, payload)
}

export const getPolicyDefinition = (id: string) => {
  return request.get<PolicyDefinition>(`${BASE_URL}/policydefinitions/${id}`)
}

export const deletePolicyDefinition = (id: string) => {
  return request.delete(`${BASE_URL}/policydefinitions/${id}`)
}

// Contract Definitions
export const createContractDefinition = (data: ContractDefinition) => {
  return request.post(`${BASE_URL}/contractdefinitions`, data)
}

export const queryContractDefinitions = (querySpec: QuerySpec = {}) => {
  const payload = {
    '@context': { '@vocab': 'https://w3id.org/edc/v0.0.1/ns/' },
    '@type': 'QuerySpec',
    ...querySpec
  }
  return request.post<ContractDefinition[]>(`${BASE_URL}/contractdefinitions/request`, payload)
}

export const deleteContractDefinition = (id: string) => {
  return request.delete(`${BASE_URL}/contractdefinitions/${id}`)
}

// Catalog
export const requestCatalog = (catalogRequest: CatalogRequest) => {
  return request.post(`${BASE_URL}/catalog/request`, catalogRequest)
}

// Contract Negotiations
export const initiateNegotiation = (contractRequest: ContractRequest) => {
  return request.post(`${BASE_URL}/contractnegotiations`, contractRequest)
}

export const queryNegotiations = (querySpec: QuerySpec = {}) => {
  const payload = {
    '@context': { '@vocab': 'https://w3id.org/edc/v0.0.1/ns/' },
    '@type': 'QuerySpec',
    ...querySpec
  }
  return request.post<ContractNegotiation[]>(`${BASE_URL}/contractnegotiations/request`, payload)
}

export const getNegotiation = (id: string) => {
  return request.get<ContractNegotiation>(`${BASE_URL}/contractnegotiations/${id}`)
}

export const terminateNegotiation = (id: string) => {
  return request.post(`${BASE_URL}/contractnegotiations/${id}/terminate`)
}

// Transfer Processes
export const initiateTransfer = (transferRequest: TransferRequest) => {
  return request.post(`${BASE_URL}/transferprocesses`, transferRequest)
}

export const queryTransferProcesses = (querySpec: QuerySpec = {}) => {
  const payload = {
    '@context': { '@vocab': 'https://w3id.org/edc/v0.0.1/ns/' },
    '@type': 'QuerySpec',
    ...querySpec
  }
  return request.post<TransferProcess[]>(`${BASE_URL}/transferprocesses/request`, payload)
}

export const getTransferProcess = (id: string) => {
  return request.get<TransferProcess>(`${BASE_URL}/transferprocesses/${id}`)
}

export const terminateTransfer = (id: string) => {
  return request.post(`${BASE_URL}/transferprocesses/${id}/terminate`)
}

// EDRs
export const queryCachedEDRs = (querySpec: QuerySpec = {}) => {
  const payload = {
    '@context': { '@vocab': 'https://w3id.org/edc/v0.0.1/ns/' },
    '@type': 'QuerySpec',
    ...querySpec
  }
  return request.post<EDR[]>(`${BASE_URL}/edrs/request`, payload)
}

export const getEDRDataAddress = (transferProcessId: string) => {
  return request.get<EDRDataAddress>(`${BASE_URL}/edrs/${transferProcessId}/dataaddress`)
}

