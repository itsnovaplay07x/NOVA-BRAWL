#!/bin/bash
# Run from service/store with the original private Store source ZIP.
set -euo pipefail
test ! -e ontrivia-store
unzip -q "$1"
cd ontrivia-store
patch -p1 < ../storefront.patch
cp ../Nova.tsx src/web/nova.tsx
npm install --ignore-scripts --no-audit --no-fund
npm run build
cd ..
node build.mjs
node ui-test.mjs
