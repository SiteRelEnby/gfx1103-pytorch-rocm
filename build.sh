#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

echo "Building PyTorch with ROCm gfx1103 support..."
echo "This will take 1-2 hours depending on your machine."
echo ""

docker build -t pytorch-gfx1103 .

echo ""
echo "Extracting wheels..."
mkdir -p wheels
docker run --rm -v "$SCRIPT_DIR/wheels:/out" pytorch-gfx1103 sh -c 'cp /wheels/*.whl /out/'

echo ""
echo "Done! Wheels are in: $SCRIPT_DIR/wheels/"
echo ""
echo "Install with:"
echo "  pip install --force-reinstall wheels/*.whl"
