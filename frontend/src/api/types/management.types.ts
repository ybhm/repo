export interface Asset {
  '@context'?: any
  '@id': string
  '@type'?: string
  properties: Record<string, any>
  dataAddress: DataAddress
}

export interface DataAddress {
  '@type': string
  type: string
  baseUrl?: string
  proxyPath?: string
  proxyQueryParams?: string
  [key: string]: any
}

export interface PolicyDefinition {
  '@context'?: any
  '@id': string
  '@type': string
  policy: Policy
}

export interface Policy {
  '@type': string
  permission?: Permission[]
  prohibition?: any[]
  obligation?: Obligation | Obligation[]
}

export interface Permission {
  action: string
  constraint?: Constraint
}

export interface Obligation {
  action: string
  constraint: Constraint
}

export interface Constraint {
  leftOperand: string
  operator: string
  rightOperand: string
}

export interface ContractDefinition {
  '@context'?: any
  '@id': string
  '@type': string
  accessPolicyId: string
  contractPolicyId: string
  assetsSelector: Criterion
}

export interface Criterion {
  '@type': string
  operandLeft: string
  operator: string
  operandRight: string | string[]
}

export interface QuerySpec {
  '@context'?: any
  '@type'?: string
  filterExpression?: any[]
  sortOrder?: 'ASC' | 'DESC'
  sortField?: string
  limit?: number
  offset?: number
}

export interface CatalogRequest {
  '@context': string[]
  '@type': string
  counterPartyAddress: string
  counterPartyId: string
  protocol: string
  querySpec?: QuerySpec
}

export interface ContractNegotiation {
  '@id': string
  '@type': string
  type: string
  protocol: string
  state: string
  counterPartyId: string
  counterPartyAddress: string
  callbackAddresses?: any[]
  contractAgreementId?: string
  errorDetail?: string
  createdAt: number
  stateTimestamp?: number
}

export interface ContractRequest {
  '@context': string[]
  '@type': string
  counterPartyAddress: string
  counterPartyId: string
  protocol: string
  policy: any
  callbackAddresses?: any[]
}

export interface TransferRequest {
  '@context': string[]
  assetId: string
  counterPartyAddress: string
  connectorId: string
  contractId: string
  dataDestination: DataAddress
  protocol: string
  transferType: string
}

export interface TransferProcess {
  '@id': string
  '@type': string
  correlationId: string
  state: string
  stateTimestamp: number
  type: string
  assetId: string
  contractId: string
  callbackAddresses: any[]
  dataDestination: DataAddress
}

export interface EDR {
  '@id': string
  '@type': string
  transferProcessId: string
  agreementId: string
  assetId: string
  providerId: string
}

export interface EDRDataAddress extends DataAddress {
  authorization: string
  authType: string
  endpoint: string
  endpointType: string
}

