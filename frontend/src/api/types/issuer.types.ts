import type { VerifiableCredential } from './identity.types'

export interface Holder {
  did: string
  participantId: string
  name: string
}

export interface AttestationDefinition {
  id: string
  attestationType: string
  configuration: Record<string, any>
}

export interface CredentialDefinition {
  id: string
  credentialType: string
  attestations: string[]
  mappings: CredentialMapping[]
  rules: CredentialRule[]
  validity?: number
  jsonSchema?: string
  jsonSchemaUrl?: string
  formats?: string[]
}

export interface CredentialMapping {
  input: string
  output: string
  required: boolean
}

export interface CredentialRule {
  type: string
  configuration: Record<string, any>
}

export interface IssuedCredential {
  credential: VerifiableCredential
  format: string
}

export interface CredentialStatusInfo {
  credentialId: string
  status: 'ISSUED' | 'REVOKED' | 'SUSPENDED' | 'ACTIVE'
  timestamp: number
}

export interface QuerySpec {
  filterExpression?: any[]
  sortOrder?: 'ASC' | 'DESC'
  sortField?: string
  limit?: number
  offset?: number
}

