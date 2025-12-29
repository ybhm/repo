#!/bin/bash

echo "🚀 MVD Dashboard - Quick Setup Script"
echo "======================================"
echo ""

# Check if Node.js is installed
if ! command -v node &> /dev/null; then
    echo "❌ Node.js is not installed. Please install Node.js 18+ first."
    exit 1
fi

echo "✅ Node.js version: $(node --version)"
echo "✅ npm version: $(npm --version)"
echo ""

# Check if backend is running
echo "🔍 Checking backend services..."
if curl -s -o /dev/null -w "%{http_code}" http://localhost:8081/api/management/v3/assets/request > /dev/null 2>&1; then
    echo "✅ Controlplane is running (port 8081)"
else
    echo "⚠️  Controlplane not detected on port 8081"
    echo "   Please start MVD backend services first!"
fi

if curl -s -o /dev/null -w "%{http_code}" http://localhost:7083/api/identity/v1alpha/participants > /dev/null 2>&1; then
    echo "✅ Identity Hub is running (port 7083)"
else
    echo "⚠️  Identity Hub not detected on port 7083"
fi
echo ""

# Install dependencies
echo "📦 Installing npm dependencies..."
npm install

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ Setup completed successfully!"
    echo ""
    echo "🎯 Next steps:"
    echo "   1. Ensure backend is seeded: cd ../MinimumViableDataspace-main && ./seed.sh"
    echo "   2. Start the dev server: npm run dev"
    echo "   3. Open browser: http://localhost:3000"
    echo ""
    echo "📚 For more info, see README.md and GETTING_STARTED.md"
else
    echo ""
    echo "❌ Installation failed. Please check the error messages above."
    exit 1
fi
