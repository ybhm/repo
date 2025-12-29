import axios, { AxiosInstance, AxiosRequestConfig, AxiosResponse, AxiosError } from 'axios'
import { ElMessage } from 'element-plus'

const service: AxiosInstance = axios.create({
  timeout: 30000,
  headers: {
    'Content-Type': 'application/json'
  }
})

// Request interceptor
service.interceptors.request.use(
  (config: any) => {
    // Add authentication token
    // For Management API, use 'password' (from backend config)
    // For Identity Hub and Issuer, they set their own headers in the API modules
    if (config.url?.includes('/api/management') || config.url?.includes('/api/catalog')) {
      config.headers['X-Api-Key'] = 'password'
    }
    
    // Allow override from sessionStorage for custom API keys
    const apiKey = sessionStorage.getItem('apiKey')
    if (apiKey && config.headers) {
      config.headers['X-Api-Key'] = apiKey
    }
    
    return config
  },
  (error: AxiosError) => {
    console.error('Request error:', error)
    return Promise.reject(error)
  }
)

// Response interceptor
service.interceptors.response.use(
  (response: AxiosResponse) => {
    return response.data
  },
  (error: AxiosError) => {
    const message = (error.response?.data as any)?.message || error.message || 'Request failed'
    ElMessage.error(message)
    console.error('Response error:', error)
    return Promise.reject(error)
  }
)

export default service

