import request from '@/utils/request'
import type {
  Holder, AttestationDefinition, CredentialDefinition,
  IssuedCredential, CredentialStatusInfo, QuerySpec
} from './types/issuer.types'

const BASE_URL = import.meta.env.VITE_ISSUER_ADMIN_URL
const CONTEXT_ID = import.meta.env.VITE_ISSUER_CONTEXT_ID
const API_KEY = import.meta.env.VITE_ISSUER_API_KEY

const headers = {
  'x-api-key': API_KEY
}

const getBaseUrl = () => `${BASE_URL}/participants/${CONTEXT_ID}`

// Holders (Participants)
export const createHolder = (holder: Holder) => {
  return request.post(`${getBaseUrl()}/holders`, holder, { headers })
}

export const updateHolder = (holder: Holder) => {
  return request.put(`${getBaseUrl()}/holders`, holder, { headers })
}

export const queryHolders = (querySpec: QuerySpec = {}) => {
  return request.post<Holder[]>(`${getBaseUrl()}/holders/query`, querySpec, { headers })
}

export const getHolder = (participantId: string) => {
  return request.get<Holder>(`${getBaseUrl()}/holders/${participantId}`, { headers })
}

// Attestation Definitions
export const createAttestationDefinition = (attestation: AttestationDefinition) => {
  return request.post(`${getBaseUrl()}/attestations`, attestation, { headers })
}

export const queryAttestationDefinitions = (querySpec: QuerySpec = {}) => {
  return request.post<AttestationDefinition[]>(`${getBaseUrl()}/attestations/query`, querySpec, { headers })
}

// Credential Definitions
export const createCredentialDefinition = (credDef: CredentialDefinition) => {
  return request.post(`${getBaseUrl()}/credentialdefinitions`, credDef, { headers })
}

export const updateCredentialDefinition = (credDef: CredentialDefinition) => {
  return request.put(`${getBaseUrl()}/credentialdefinitions`, credDef, { headers })
}

export const queryCredentialDefinitions = (querySpec: QuerySpec = {}) => {
  return request.post<CredentialDefinition[]>(`${getBaseUrl()}/credentialdefinitions/query`, querySpec, { headers })
}

export const getCredentialDefinition = (id: string) => {
  return request.get<CredentialDefinition>(`${getBaseUrl()}/credentialdefinitions/${id}`, { headers })
}

export const deleteCredentialDefinition = (id: string) => {
  return request.delete(`${getBaseUrl()}/credentialdefinitions/${id}`, { headers })
}

// Credentials Management
export const queryCredentials = (querySpec: QuerySpec = {}) => {
  return request.post<IssuedCredential[]>(`${getBaseUrl()}/credentials/query`, querySpec, { headers })
}

export const getCredentials = (participantId: string) => {
  return request.get<IssuedCredential[]>(`${getBaseUrl()}/credentials/${participantId}`, { headers })
}

export const revokeCredential = (credentialId: string) => {
  return request.post(`${getBaseUrl()}/credentials/${credentialId}/revoke`, {}, { headers })
}

export const suspendCredential = (credentialId: string) => {
  return request.post(`${getBaseUrl()}/credentials/${credentialId}/suspend`, {}, { headers })
}

export const resumeCredential = (credentialId: string) => {
  return request.post(`${getBaseUrl()}/credentials/${credentialId}/resume`, {}, { headers })
}

export const checkCredentialStatus = (credentialId: string) => {
  return request.get<CredentialStatusInfo>(`${getBaseUrl()}/credentials/${credentialId}/status`, { headers })
}

// Issuance Processes
export const queryIssuanceProcesses = (querySpec: QuerySpec = {}) => {
  return request.post(`${getBaseUrl()}/issuanceprocesses/query`, querySpec, { headers })
}

