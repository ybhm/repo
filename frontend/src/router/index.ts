import { createRouter, createWebHistory, RouteRecordRaw } from 'vue-router'

const routes: RouteRecordRaw[] = [
  {
    path: '/',
    component: () => import('@/components/Layout/MainLayout.vue'),
    redirect: '/dashboard',
    children: [
      {
        path: '/dashboard',
        name: 'Dashboard',
        component: () => import('@/views/Dashboard/Index.vue'),
        meta: { title: 'Dashboard', icon: 'Monitor' }
      },
      {
        path: '/catalog',
        name: 'CatalogBrowser',
        component: () => import('@/views/Catalog/CatalogBrowser.vue'),
        meta: { title: 'Catalog Browser', icon: 'Box' }
      },
      {
        path: '/contracts',
        name: 'Contracts',
        component: () => import('@/views/Contracts/Negotiations.vue'),
        meta: { title: 'Contract Negotiations', icon: 'Document' }
      },
      {
        path: '/transfers',
        name: 'Transfers',
        component: () => import('@/views/Transfers/TransferProcesses.vue'),
        meta: { title: 'Transfer Processes', icon: 'Upload' }
      },
      {
        path: '/data-viewer',
        name: 'DataViewer',
        component: () => import('@/views/Data/DataViewer.vue'),
        meta: { title: 'Data Viewer', icon: 'DataAnalysis' }
      },
      {
        path: '/identity',
        name: 'Identity',
        redirect: '/identity/participants',
        meta: { title: 'Identity Management', icon: 'User' },
        children: [
          {
            path: 'participants',
            name: 'Participants',
            component: () => import('@/views/Identity/Participants.vue'),
            meta: { title: 'Participants' }
          },
          {
            path: 'dids',
            name: 'DIDs',
            component: () => import('@/views/Identity/DIDs.vue'),
            meta: { title: 'DID Documents' }
          },
          {
            path: 'credentials',
            name: 'Credentials',
            component: () => import('@/views/Identity/Credentials.vue'),
            meta: { title: 'Credentials' }
          },
          {
            path: 'keypairs',
            name: 'KeyPairs',
            component: () => import('@/views/Identity/KeyPairs.vue'),
            meta: { title: 'Key Pairs' }
          }
        ]
      },
      {
        path: '/policies',
        name: 'Policies',
        component: () => import('@/views/Policies/PolicyManager.vue'),
        meta: { title: 'Policy Manager', icon: 'Document' }
      },
      {
        path: '/assets',
        name: 'Assets',
        component: () => import('@/views/Assets/AssetManager.vue'),
        meta: { title: 'Asset Manager', icon: 'Folder' }
      },
      {
        path: '/issuer',
        name: 'Issuer',
        redirect: '/issuer/holders',
        meta: { title: 'Issuer Service', icon: 'Stamp' },
        children: [
          {
            path: 'holders',
            name: 'HolderManagement',
            component: () => import('@/views/Issuer/HolderManagement.vue'),
            meta: { title: 'Holder Management' }
          },
          {
            path: 'attestations',
            name: 'AttestationDefinitions',
            component: () => import('@/views/Issuer/AttestationDefinitions.vue'),
            meta: { title: 'Attestation Definitions' }
          },
          {
            path: 'credential-defs',
            name: 'CredentialDefinitions',
            component: () => import('@/views/Issuer/CredentialDefinitions.vue'),
            meta: { title: 'Credential Definitions' }
          },
          {
            path: 'credentials',
            name: 'IssuedCredentials',
            component: () => import('@/views/Issuer/IssuedCredentials.vue'),
            meta: { title: 'Issued Credentials' }
          }
        ]
      },
      {
        path: '/settings',
        name: 'Settings',
        component: () => import('@/views/Settings/Configuration.vue'),
        meta: { title: 'Settings', icon: 'Setting' }
      }
    ]
  }
]

const router = createRouter({
  history: createWebHistory(),
  routes
})

export default router

