#!/bin/bash

# Fix package-lock.json sync issue for Coolify deployment

echo "========================================"
echo "Fixing package-lock.json..."
echo "========================================"
echo ""

# Check if in git repo
if [ ! -d ".git" ]; then
    echo "ERROR: Not in a git repository. Please run this script from the project root."
    exit 1
fi

echo "Step 1/4: Running npm install..."
npm install
if [ $? -ne 0 ]; then
    echo "ERROR: npm install failed"
    exit 1
fi

echo "✓ Dependencies installed / updated"
echo ""

echo "Step 2/4: Checking package-lock.json..."
if [ -f "package-lock.json" ]; then
    echo "✓ package-lock.json found"
else
    echo "✗ package-lock.json not found"
fi
echo ""

echo "Step 3/4: Committing changes..."
git add package.json package-lock.json
git commit -m "Fix package-lock.json sync issue for Coolify Docker build"
echo "✓ Changes committed locally"
echo ""

echo "Step 4/4: Pushing to GitHub..."
git push origin main
if [ $? -ne 0 ]; then
    echo "ERROR: git push failed"
    exit 1
fi

echo "✓ Pushed to GitHub"
echo ""

echo "========================================"
echo "✓ Fix completed successfully!"
echo "========================================"
echo ""
echo "Coolify will now automatically re-deploy with the fixed lockfile."
echo "You can check the progress at:"
echo "  https://coolify.io"
echo ""
echo "Or check GitHub Actions:"
echo "  https://github.com/zaplakhov/game-river-raid/actions"
