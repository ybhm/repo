import request from '@/utils/request'
import type {
  Participant, KeyPairResource, DIDDocument,
  VerifiableCredential, CredentialRequest, QuerySpec
} from './types/identity.types'

const BASE_URL = import.meta.env.VITE_IDENTITY_HUB_URL
const API_KEY = import.meta.env.VITE_IDENTITY_HUB_API_KEY

const headers = {
  'X-Api-Key': API_KEY
}

// Participants
export const getAllParticipants = () => {
  return request.get<Participant[]>(`${BASE_URL}/participants`, { headers })
}

export const getParticipant = (id: string) => {
  return request.get<Participant>(`${BASE_URL}/participants/${id}`, { headers })
}

export const createParticipant = (data: Participant) => {
  return request.post(`${BASE_URL}/participants`, data, { headers })
}

export const updateParticipantRoles = (id: string, roles: string[]) => {
  return request.put(`${BASE_URL}/participants/${id}/roles`, roles, { headers })
}

export const setParticipantState = (id: string, isActive: boolean) => {
  return request.post(`${BASE_URL}/participants/${id}/state?isActive=${isActive}`, {}, { headers })
}

export const deleteParticipant = (id: string) => {
  return request.delete(`${BASE_URL}/participants/${id}`, { headers })
}

// KeyPairs
export const getKeypairsForParticipant = (participantId: string) => {
  return request.get<KeyPairResource[]>(`${BASE_URL}/participants/${participantId}/keypairs`, { headers })
}

export const getAllKeypairs = () => {
  return request.get<KeyPairResource[]>(`${BASE_URL}/keypairs`, { headers })
}

export const addKeypair = (participantId: string, keyData: any) => {
  return request.put(`${BASE_URL}/participants/${participantId}/keypairs`, keyData, { headers })
}

export const rotateKey = (participantId: string, keyId: string, newKeyData: any) => {
  return request.post(`${BASE_URL}/participants/${participantId}/keypairs/${keyId}/rotate`, newKeyData, { headers })
}

export const revokeKey = (participantId: string, keyId: string) => {
  return request.post(`${BASE_URL}/participants/${participantId}/keypairs/${keyId}/revoke`, {}, { headers })
}

// DIDs
export const getAllDIDs = () => {
  return request.get<DIDDocument[]>(`${BASE_URL}/dids`, { headers })
}

export const queryDIDs = (participantId: string, querySpec: QuerySpec = {}) => {
  return request.post<DIDDocument[]>(`${BASE_URL}/participants/${participantId}/dids/query`, querySpec, { headers })
}

export const publishDID = (participantId: string, did: string) => {
  return request.post(`${BASE_URL}/participants/${participantId}/dids/publish`, { did }, { headers })
}

export const unpublishDID = (participantId: string, did: string) => {
  return request.post(`${BASE_URL}/participants/${participantId}/dids/unpublish`, { did }, { headers })
}

export const deleteDID = (participantId: string, did: string) => {
  return request.delete(`${BASE_URL}/participants/${participantId}/dids`, {
    headers,
    data: { did }
  } as any)
}

export const getDIDState = (participantId: string, did: string) => {
  return request.post(`${BASE_URL}/participants/${participantId}/dids/state`, { did }, { headers })
}

export const addEndpoint = (participantId: string, did: string, endpoint: any) => {
  return request.post(`${BASE_URL}/participants/${participantId}/dids/${did}/endpoints`, endpoint, { headers })
}

// Credentials
export const getAllCredentials = () => {
  return request.get<VerifiableCredential[]>(`${BASE_URL}/credentials`, { headers })
}

export const getCredential = (participantId: string, credentialId: string) => {
  return request.get<VerifiableCredential>(`${BASE_URL}/participants/${participantId}/credentials/${credentialId}`, { headers })
}

export const queryCredentialsByType = (participantId: string, type: string) => {
  return request.get<VerifiableCredential[]>(`${BASE_URL}/participants/${participantId}/credentials?type=${type}`, { headers })
}

export const makeCredentialRequest = (participantIdBase64: string, credentialRequest: CredentialRequest) => {
  return request.post(`${BASE_URL}/participants/${participantIdBase64}/credentials/request`, credentialRequest, { headers })
}

export const getCredentialRequest = (participantIdBase64: string, requestId: string) => {
  return request.get(`${BASE_URL}/participants/${participantIdBase64}/credentials/request/${requestId}`, { headers })
}

