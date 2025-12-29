# MVD Dashboard - Vue3 Frontend

A modern, full-featured Vue3 + TypeScript + Element Plus dashboard for Eclipse Dataspace Connector's MinimumViableDataspace (MVD) backend.

## 🚀 Features

- **📊 Dashboard** - Real-time system status monitoring
- **📦 Catalog Browser** - Browse and search dataspace catalogs
- **🤝 Contract Negotiations** - Initiate and monitor contract negotiations
- **📤 Transfer Processes** - Manage data transfers and EDRs
- **🔐 Identity Management** - Full participant, DID, credential, and keypair management
- **📜 Policy Manager** - Create and manage access policies
- **📁 Asset Manager** - CRUD operations for data assets
- **🏢 Issuer Service** - Complete issuer administration (holders, attestations, credential definitions)
- **⚙️ Settings** - Environment configuration

## 🏗️ Tech Stack

- **Vue 3** - Composition API with `<script setup>`
- **TypeScript** - Full type safety
- **Element Plus** - Modern UI component library
- **Pinia** - State management
- **Vue Router** - Client-side routing
- **Axios** - HTTP client
- **Vite** - Fast build tool

## 📁 Project Structure

```
frontend/
├── public/                   # Static assets
├── src/
│   ├── api/                  # API service layer
│   │   ├── types/            # TypeScript type definitions
│   │   ├── management.ts     # Controlplane Management API
│   │   ├── catalog.ts        # Catalog API
│   │   ├── identity-hub.ts   # Identity Hub API
│   │   └── issuer-service.ts # Issuer Service API
│   ├── components/           # Reusable components
│   │   ├── Layout/           # Layout components
│   │   └── Common/           # Common components
│   ├── router/               # Vue Router configuration
│   ├── store/                # Pinia stores
│   ├── utils/                # Utilities (axios wrapper, constants)
│   ├── views/                # Page views
│   │   ├── Dashboard/        # Dashboard page
│   │   ├── Catalog/          # Catalog browser
│   │   ├── Contracts/        # Contract negotiations
│   │   ├── Transfers/        # Transfer processes
│   │   ├── Identity/         # Identity management (4 pages)
│   │   ├── Policies/         # Policy manager
│   │   ├── Assets/           # Asset manager
│   │   ├── Issuer/           # Issuer service (4 pages)
│   │   └── Settings/         # Configuration
│   ├── App.vue
│   └── main.ts
├── .env.development          # Development environment variables
├── .env.production           # Production environment variables
├── vite.config.ts            # Vite configuration
├── tsconfig.json             # TypeScript configuration
└── package.json
```

## 📦 Installation

### Prerequisites

- Node.js 18+ and npm
- Running MVD backend services (see parent directory README)

### Install Dependencies

```bash
cd frontend
npm install
```

## 🏃 Running the Application

### Development Mode

```bash
npm run dev
```

The application will be available at **http://localhost:3000**

### Production Build

```bash
npm run build
npm run preview
```

## 🔧 Configuration

### Backend URLs

Update `.env.development` with your backend service URLs:

```env
# Management API (Controlplane)
VITE_MANAGEMENT_API_URL=http://localhost:8081/api/management/v3
VITE_CATALOG_API_URL=http://localhost:8081/api/catalog/v1alpha

# Identity Hub API
VITE_IDENTITY_HUB_URL=http://localhost:7083/api/identity/v1alpha
VITE_IDENTITY_HUB_API_KEY=c3VwZXItdXNlcg==.c3VwZXItc2VjcmV0LWtleQo=

# Issuer Service API
VITE_ISSUER_ADMIN_URL=http://localhost:10013/api/admin/v1alpha
VITE_ISSUER_CONTEXT_ID=ZGlkOndlYjpsb2NhbGhvc3QlM0ExMDEwMA==
VITE_ISSUER_API_KEY=c3VwZXItdXNlcg==.c3VwZXItc2VjcmV0LWtleQo=

# Provider Info
VITE_PROVIDER_DSP_URL=http://localhost:8092/api/dsp
VITE_PROVIDER_ID=did:web:localhost%3A7093
```

### Proxy Configuration

Vite dev server proxies API requests to avoid CORS issues:

- `/api/*` → `http://localhost:8081` (Controlplane)
- `/identity/*` → `http://localhost:7083` (Identity Hub)
- `/issuer/*` → `http://localhost:10013` (Issuer Service)

## 🎯 Usage Guide

### 1. Start Backend Services

From the MVD project root:

```bash
# Start all services using IntelliJ run configuration "dataspace"
# Or manually start each service

# After services are running, seed the dataspace:
./seed.sh
```

### 2. Access the Dashboard

Navigate to http://localhost:3000

### 3. Common Workflows

#### **Browse Catalog**
1. Navigate to **Catalog Browser**
2. Click **Refresh Catalog** to fetch latest datasets
3. View asset details and policies
4. Click **Negotiate** to start contract negotiation

#### **Contract Negotiation**
1. Navigate to **Contract Negotiations**
2. Click **Initiate Negotiation**
3. Fill in asset ID and policy ID (from catalog)
4. Monitor negotiation status (auto-refreshes every 5s)
5. Once **FINALIZED**, click **Transfer** to initiate data transfer

#### **Data Transfer**
1. Navigate to **Transfer Processes**
2. Click **Initiate Transfer** (or use link from negotiation)
3. Provide contract agreement ID
4. Monitor transfer status
5. Once **STARTED**, click **Get EDR** to retrieve access token
6. Copy authorization token to access data

#### **Identity Management**
1. Navigate to **Identity > Participants**
2. Create/manage participants with DID and keypairs
3. Manage roles and activation status
4. View **DIDs**, **Credentials**, and **KeyPairs** in respective tabs

#### **Issuer Administration**
1. Navigate to **Issuer Service > Holder Management**
2. Create holders (credential recipients)
3. Define **Attestation Definitions** (data sources)
4. Create **Credential Definitions** (credential schemas)
5. Monitor **Issued Credentials** and manage revocation

## 🔑 API Authentication

The dashboard uses API keys for authentication:

- **Identity Hub**: `X-Api-Key` header (configured in .env)
- **Issuer Service**: `x-api-key` header (configured in .env)
- **Management API**: No authentication in local development

Default API keys match the MVD backend defaults.

## 🐛 Troubleshooting

### Backend Not Responding

Ensure all MVD backend services are running:

```bash
# Check if services are listening
lsof -i :8081  # Controlplane
lsof -i :7083  # Identity Hub
lsof -i :10013 # Issuer Service
```

### CORS Errors

The Vite proxy should handle CORS. If you see CORS errors:

1. Ensure you're using the dev server (`npm run dev`)
2. Check `vite.config.ts` proxy configuration
3. Verify backend URLs in `.env.development`

### Empty Catalog

1. Ensure backend is seeded: `./seed.sh`
2. Check that catalog server is running
3. Verify provider ID and DSP URL in environment variables

## 📚 API Endpoints Reference

### Management API (Controlplane)
- `POST /api/management/v3/assets` - Create asset
- `POST /api/management/v3/assets/request` - Query assets
- `POST /api/management/v3/policydefinitions` - Create policy
- `POST /api/management/v3/contractdefinitions` - Create contract definition
- `POST /api/management/v3/catalog/request` - Request catalog
- `POST /api/management/v3/contractnegotiations` - Initiate negotiation
- `POST /api/management/v3/contractnegotiations/request` - Query negotiations
- `POST /api/management/v3/transferprocesses` - Initiate transfer
- `POST /api/management/v3/transferprocesses/request` - Query transfers
- `GET /api/management/v3/edrs/{id}/dataaddress` - Get EDR token

### Identity Hub API
- `GET /api/identity/v1alpha/participants` - Get all participants
- `POST /api/identity/v1alpha/participants` - Create participant
- `GET /api/identity/v1alpha/dids` - Get all DIDs
- `GET /api/identity/v1alpha/credentials` - Get all credentials
- `GET /api/identity/v1alpha/keypairs` - Get all keypairs

### Issuer Service API
- `POST /api/admin/v1alpha/participants/{id}/holders` - Create holder
- `POST /api/admin/v1alpha/participants/{id}/attestations` - Create attestation
- `POST /api/admin/v1alpha/participants/{id}/credentialdefinitions` - Create credential definition
- `POST /api/admin/v1alpha/participants/{id}/credentials/{id}/revoke` - Revoke credential

## 🎨 UI Screenshots

The dashboard features:
- Clean, modern design with Element Plus components
- Dark sidebar navigation
- Real-time status indicators
- Auto-refreshing tables for negotiations and transfers
- JSON viewer with copy/download functionality
- Form validation and error handling
- Responsive layout

## 📄 License

Apache License 2.0 (same as parent MVD project)

## 🤝 Contributing

This frontend is designed specifically for the MinimumViableDataspace demo project.

## 📞 Support

For issues related to:
- **Frontend**: Check browser console for errors
- **Backend APIs**: Refer to MVD documentation
- **EDC Components**: See Eclipse EDC documentation

## 🔗 Related Links

- [Eclipse Dataspace Components](https://github.com/eclipse-edc/Connector)
- [MinimumViableDataspace Backend](../README.md)
- [Element Plus Documentation](https://element-plus.org/)
- [Vue 3 Documentation](https://vuejs.org/)

---

**Happy Coding! 🚀**

