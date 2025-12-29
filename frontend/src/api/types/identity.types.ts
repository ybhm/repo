export interface Participant {
  participantId: string
  did: string
  roles?: string[]
  serviceEndpoints?: ServiceEndpoint[]
  active?: boolean
  key?: KeyDescriptor
}

export interface ServiceEndpoint {
  id: string
  type: string
  serviceEndpoint: string
}

export interface KeyDescriptor {
  keyId: string
  privateKeyAlias: string
  keyGeneratorParams?: KeyGeneratorParams
  publicKeyPem?: string
}

export interface KeyGeneratorParams {
  algorithm: string
  curve?: string
}

export interface KeyPairResource {
  keyId: string
  participantId: string
  privateKeyAlias: string
  publicKeyJwk: any
  timestamp: number
  state: string
}

export interface DIDDocument {
  '@context': string[]
  id: string
  verificationMethod: VerificationMethod[]
  authentication: string[]
  service?: ServiceEndpoint[]
}

export interface VerificationMethod {
  id: string
  type: string
  controller: string
  publicKeyMultibase?: string
  publicKeyJwk?: any
}

export interface VerifiableCredential {
  '@context': string[]
  id: string
  type: string[]
  issuer: Issuer
  issuanceDate: string
  expirationDate?: string
  credentialSubject: CredentialSubject
  credentialStatus?: CredentialStatus[]
  proof?: Proof
}

export interface Issuer {
  id: string
  [key: string]: any
}

export interface CredentialSubject {
  id: string
  [key: string]: any
}

export interface CredentialStatus {
  id: string
  type: string
}

export interface Proof {
  type: string
  created: string
  proofPurpose: string
  verificationMethod: string
  jws?: string
}

export interface CredentialRequest {
  issuerDid: string
  holderPid: string
  credentials: CredentialSpec[]
}

export interface CredentialSpec {
  format: string
  credentialType: string
}

export interface QuerySpec {
  filterExpression?: any[]
  sortOrder?: 'ASC' | 'DESC'
  sortField?: string
  limit?: number
  offset?: number
}

