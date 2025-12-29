/// <reference types="vite/client" />

declare module '*.vue' {
  import type { DefineComponent } from 'vue'
  const component: DefineComponent<{}, {}, any>
  export default component
}

interface ImportMetaEnv {
  readonly VITE_MANAGEMENT_API_URL: string
  readonly VITE_CATALOG_API_URL: string
  readonly VITE_IDENTITY_HUB_URL: string
  readonly VITE_IDENTITY_HUB_API_KEY: string
  readonly VITE_ISSUER_ADMIN_URL: string
  readonly VITE_ISSUER_CONTEXT_ID: string
  readonly VITE_ISSUER_API_KEY: string
  readonly VITE_PROVIDER_DSP_URL: string
  readonly VITE_PROVIDER_ID: string
  readonly VITE_PROVIDER_PUBLIC_API: string
  readonly VITE_CATALOG_SERVER_DSP_URL: string
  readonly VITE_CONSUMER_ID: string
}

interface ImportMeta {
  readonly env: ImportMetaEnv
}

