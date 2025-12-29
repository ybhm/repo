# 🚀 Getting Started with MVD Dashboard

This guide will help you set up and run the MVD Dashboard frontend in just a few minutes.

## Prerequisites Checklist

Before starting, ensure you have:

- ✅ Node.js 18+ installed (`node --version`)
- ✅ npm or yarn installed (`npm --version`)
- ✅ MVD backend services running (see [Backend Setup](#backend-setup))
- ✅ Backend seeded with initial data

## Quick Start (5 Minutes)

### Step 1: Install Dependencies

```bash
cd frontend
npm install
```

This will install all required packages (~30 seconds).

### Step 2: Start Backend Services

From the MVD project root directory:

```bash
# Option A: Using IntelliJ IDEA
# 1. Open the MVD project in IntelliJ
# 2. Run the "dataspace" configuration
# 3. Wait for all services to start (~30 seconds)
# 4. Run: ./seed.sh

# Option B: Manual start (if needed)
# Start each service individually and then run ./seed.sh
```

**Verify backend is running:**

```bash
# These should all return responses:
curl http://localhost:8081/api/management/v3/assets/request -X POST -H "Content-Type: application/json" -d '{"@context": {"@vocab": "https://w3id.org/edc/v0.0.1/ns/"}, "@type": "QuerySpec"}'
curl http://localhost:7083/api/identity/v1alpha/participants -H "X-Api-Key: c3VwZXItdXNlcg==.c3VwZXItc2VjcmV0LWtleQo="
```

### Step 3: Start Frontend Dev Server

```bash
npm run dev
```

You should see:

```
VITE v5.x.x  ready in xxx ms

➜  Local:   http://localhost:3000/
➜  Network: use --host to expose
➜  press h to show help
```

### Step 4: Open in Browser

Navigate to: **http://localhost:3000**

You should see the MVD Dashboard with:
- Sidebar navigation
- Dashboard showing system status
- Asset, negotiation, transfer, and participant counts

## 🎯 First-Time Workflow

### Try the Complete Data Flow

Follow these steps to experience the full EDC dataspace workflow:

#### 1️⃣ Browse the Catalog

1. Click **Catalog Browser** in the sidebar
2. Click **Refresh Catalog** button
3. You should see datasets like `asset-1`, `asset-2`, and linked catalog assets
4. Click **Details** on `asset-1` to view its policy
5. Copy the policy ID from the JSON (looks like `bWVtYmVyLWFuZC1wY2YtZGVm:...`)

#### 2️⃣ Initiate Contract Negotiation

1. Click **Negotiate** button on `asset-1` (or navigate to Contract Negotiations)
2. Form should be pre-filled from catalog
3. Verify:
   - Counter Party ID: `did:web:localhost%3A7093`
   - Asset ID: `asset-1`
   - Policy ID: (the copied ID)
4. Click **Initiate**
5. Watch the negotiation status change (auto-refreshes every 5s):
   - `REQUESTING` → `REQUESTED` → `AGREEING` → `AGREED` → `FINALIZED`
6. Once `FINALIZED`, a **Contract Agreement ID** appears
7. Click **Transfer** button

#### 3️⃣ Initiate Data Transfer

1. Form is pre-filled with contract ID and asset ID
2. Verify counter party address and connector ID
3. Click **Initiate Transfer**
4. Watch transfer status (auto-refreshes every 5s):
   - `INITIAL` → `PROVISIONING` → `REQUESTING` → `STARTED`
5. Once `STARTED`, click **Get EDR** button

#### 4️⃣ Access the Data

1. EDR dialog shows:
   - Authorization token (JWT)
   - Data endpoint URL
2. Click **Copy** to copy the auth token
3. The token can be used to access data from the provider's public API

Alternatively, use the Postman collection in the backend to test data access.

## 🔧 Configuration Tips

### Changing Backend URLs

Edit `.env.development`:

```env
# If your backend runs on different ports:
VITE_MANAGEMENT_API_URL=http://localhost:9081/api/management/v3
VITE_IDENTITY_HUB_URL=http://localhost:9083/api/identity/v1alpha
```

Then restart the dev server.

### Using Kubernetes Backend

If running backend in Kubernetes, update `.env.development`:

```env
VITE_MANAGEMENT_API_URL=http://localhost/consumer/management/api/management/v3
VITE_IDENTITY_HUB_URL=http://localhost/consumer/cs/api/identity/v1alpha
# ... etc
```

Make sure you have `kubectl port-forward` set up for ingress.

## 🐛 Common Issues & Solutions

### Issue: "Network Error" on API calls

**Solution:**
1. Check if backend services are running
2. Verify URLs in `.env.development`
3. Check browser console for CORS errors
4. Ensure Vite proxy is working (check `vite.config.ts`)

### Issue: Empty tables/no data

**Solution:**
1. Ensure backend is seeded: `cd .. && ./seed.sh`
2. Check browser Network tab for failed API requests
3. Verify API keys match backend configuration

### Issue: Negotiation/Transfer stuck in progress

**Solution:**
1. Check backend logs for errors
2. Verify credentials are properly configured in backend
3. Ensure policy IDs match between catalog and negotiation
4. Wait longer - some processes take 10-30 seconds

### Issue: Import errors during build

**Solution:**
```bash
# Clear node_modules and reinstall
rm -rf node_modules package-lock.json
npm install
```

## 📊 Performance Tips

### Development

- Use auto-refresh intervals wisely (currently 5s for negotiations/transfers)
- Limit query results with `limit` parameter in API calls
- Use browser dev tools to monitor network requests

### Production

```bash
# Build optimized production bundle
npm run build

# Preview production build locally
npm run preview

# Serve with nginx or any static file server
```

## 🔐 Security Notes

⚠️ **Important**: This is a DEMO application!

- API keys are hardcoded in `.env` files (NOT for production!)
- No authentication/authorization on frontend routes
- Credentials are visible in browser
- CORS is bypassed via proxy

**For production:**
- Implement proper authentication (OAuth2, OIDC)
- Use environment-specific secrets management
- Add route guards for protected pages
- Enable HTTPS
- Implement proper RBAC

## 📚 Next Steps

Once the basic workflow works:

1. **Explore Identity Management**
   - Create new participants
   - Manage DIDs and keypairs
   - View credentials

2. **Try Issuer Service**
   - Create holders
   - Define attestations
   - Issue credentials

3. **Experiment with Policies**
   - Create custom policies
   - Test different access levels
   - Try membership-only vs. sensitive data policies

4. **Customize the UI**
   - Modify colors in components
   - Add new views
   - Extend API services

## 🎓 Learning Resources

### Understanding EDC Concepts

- **Assets**: Data resources available for sharing
- **Policies**: Access control rules (ODRL format)
- **Contract Definitions**: Links policies to assets
- **Negotiations**: Process of agreeing on contract terms
- **Transfers**: Actual data transfer process
- **EDR**: Token to access transferred data

### Understanding DCP (Decentralized Claims Protocol)

- **DIDs**: Decentralized identifiers for participants
- **Verifiable Credentials**: Attestations about participants
- **Presentations**: Proving credentials without revealing all data
- **Identity Hub**: Manages identities and credentials

## 💡 Tips & Tricks

### Using Browser DevTools

1. Open Network tab to see API requests/responses
2. Use Vue DevTools extension for debugging
3. Console shows detailed error messages

### Postman Integration

The backend includes a Postman collection. You can:
1. Import it to Postman
2. Use it alongside the dashboard
3. Compare responses between Postman and dashboard

### Code Exploration

- All API calls are in `src/api/` - easy to extend
- View components in `src/views/` - self-contained
- Types in `src/api/types/` - full TypeScript support
- Utilities in `src/utils/` - reusable helpers

---

**Need Help?**

- Check browser console for errors
- Review backend logs
- Consult MVD documentation in parent directory
- Check EDC documentation online

**Happy exploring the dataspace! 🌐**

