import request from '@/utils/request'
import type { QuerySpec } from './types/management.types'

// Use environment variable or fallback to relative path for proxy
const BASE_URL = import.meta.env.VITE_CATALOG_API_URL || '/api/catalog/v1alpha'

export const queryCachedCatalog = (querySpec: QuerySpec = {}) => {
  const payload = {
    '@context': ['https://w3id.org/edc/connector/management/v0.0.1'],
    '@type': 'QuerySpec',
    ...querySpec
  }
  return request.post(`${BASE_URL}/catalog/query`, payload)
}

