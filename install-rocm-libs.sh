#!/bin/bash
set -e

# Extracts ROCm shared libraries from the build container so PyTorch
# can find them on the host without a full ROCm install.
#
# Run this after build.sh completes. Requires the pytorch-gfx1103
# Docker image to still exist.

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
DEST="${1:-$SCRIPT_DIR/rocm-libs}"

echo "Extracting ROCm libraries to: $DEST"
mkdir -p "$DEST"

docker run --rm -v "$DEST:/out" pytorch-gfx1103 bash -c '
  set -e
  # Core ROCm runtime libs needed by torch
  libs=(
    /opt/rocm/lib/libamdhip64.so*
    /opt/rocm/lib/libhiprtc.so*
    /opt/rocm/lib/libhsa-runtime64.so*
    /opt/rocm/lib/librocblas.so*
    /opt/rocm/lib/librocfft.so*
    /opt/rocm/lib/librocsolver.so*
    /opt/rocm/lib/librocsparse.so*
    /opt/rocm/lib/libhipblas.so*
    /opt/rocm/lib/libhipsparse.so*
    /opt/rocm/lib/libhipfft.so*
    /opt/rocm/lib/libMIOpen.so*
    /opt/rocm/lib/librccl.so*
    /opt/rocm/lib/libamd_comgr.so*
    /opt/rocm/lib/librocm_smi64.so*
    /opt/rocm/lib/libroctracer64.so*
    /opt/rocm/lib/librocprofiler-register.so*
    /opt/rocm/lib/libhipblaslt.so*
    /opt/rocm/lib/librocroller.so*
  )
  for pattern in "${libs[@]}"; do
    cp -a $pattern /out/ 2>/dev/null || true
  done
  # Tensile data files for rocBLAS
  if [ -d /opt/rocm/lib/rocblas/library ]; then
    mkdir -p /out/rocblas/library
    cp -a /opt/rocm/lib/rocblas/library/* /out/rocblas/library/
  fi
  # MIOpen databases
  if [ -d /opt/rocm/lib/miopen/db ]; then
    mkdir -p /out/miopen/db
    cp -a /opt/rocm/lib/miopen/db/* /out/miopen/db/
  fi
'

echo ""
echo "Done. To use, add to your environment:"
echo "  export LD_LIBRARY_PATH=\"$DEST:\$LD_LIBRARY_PATH\""
echo "  export ROCBLAS_TENSILE_LIBPATH=\"$DEST/rocblas/library\""
echo "  export MIOPEN_SYSTEM_DB_PATH=\"$DEST/miopen/db\""
