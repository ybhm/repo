import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'
import path from 'path'
import { fileURLToPath } from 'url'

const __dirname = path.dirname(fileURLToPath(import.meta.url))

export default defineConfig({
  plugins: [vue()],
  /**
   * Local demo defaults (override by exporting these env vars before `npm run dev`):
   * - VITE_MANAGEMENT_API_URL (defaults to consumer management via dev-proxy)
   * - VITE_CONSUMER_MANAGEMENT_API_URL
   * - VITE_PROVIDER_MANAGEMENT_API_URL
   * - VITE_CATALOG_API_URL
   * - VITE_PROVIDER_DSP_URL
   * - VITE_PROVIDER_ID
   * - VITE_CONSUMER_ID
   * - VITE_EDC_API_VERSION: 'v3' (default) or 'v4beta'
   */
  define: {
    'import.meta.env.VITE_EDC_API_VERSION': JSON.stringify(process.env.VITE_EDC_API_VERSION ?? 'v3'),
    // By default, the dashboard talks to the *consumer* management API (it orchestrates catalog/negotiation/transfer).
    // For provider-side seeding, you can point specific calls at VITE_PROVIDER_MANAGEMENT_API_URL if/when implemented.
    'import.meta.env.VITE_CONSUMER_MANAGEMENT_API_URL': JSON.stringify(
      process.env.VITE_CONSUMER_MANAGEMENT_API_URL ??
      `/api/management/${process.env.VITE_EDC_API_VERSION ?? 'v3'}`
    ),
    'import.meta.env.VITE_PROVIDER_MANAGEMENT_API_URL': JSON.stringify(
      process.env.VITE_PROVIDER_MANAGEMENT_API_URL ??
      `/api-provider/api/management/${process.env.VITE_EDC_API_VERSION ?? 'v3'}`
    ),
    'import.meta.env.VITE_MANAGEMENT_API_URL': JSON.stringify(
      process.env.VITE_MANAGEMENT_API_URL ??
      (process.env.VITE_CONSUMER_MANAGEMENT_API_URL ?? `/api/management/${process.env.VITE_EDC_API_VERSION ?? 'v3'}`)
    ),
    'import.meta.env.VITE_CATALOG_API_URL': JSON.stringify(process.env.VITE_CATALOG_API_URL ?? '/api/catalog/v1alpha'),
    'import.meta.env.VITE_PROVIDER_DSP_URL': JSON.stringify(process.env.VITE_PROVIDER_DSP_URL ?? 'http://localhost:9193/protocol/2025-1'),
    'import.meta.env.VITE_PROVIDER_ID': JSON.stringify(process.env.VITE_PROVIDER_ID ?? 'provider'),
    'import.meta.env.VITE_CONSUMER_ID': JSON.stringify(process.env.VITE_CONSUMER_ID ?? 'consumer')
  },
  resolve: {
    alias: {
      '@': path.resolve(__dirname, 'src')
    }
  },
  server: {
    port: 3000,
    proxy: {
      // Federated Catalog query API (local demo)
      '/api/catalog': {
        target: 'http://localhost:8181',
        changeOrigin: true,
        rewrite: (path) => path
      },
      // Consumer Management API (local demo)
      '/api': {
        target: 'http://localhost:9291',
        changeOrigin: true,
        rewrite: (path) => path
      },
      // Provider Management API (local demo) - optional helper route for future provider-seeding UI
      '/api-provider': {
        target: 'http://localhost:9191',
        changeOrigin: true,
        rewrite: (path) => path.replace(/^\/api-provider/, '')
      },
      // Optional protocol proxies (avoid CORS if you ever call protocol endpoints from the browser)
      '/provider-protocol': {
        target: 'http://localhost:9193',
        changeOrigin: true,
        rewrite: (path) => path.replace(/^\/provider-protocol/, '/protocol')
      },
      '/consumer-protocol': {
        target: 'http://localhost:9293',
        changeOrigin: true,
        rewrite: (path) => path.replace(/^\/consumer-protocol/, '/protocol')
      },
    }
  }
})

