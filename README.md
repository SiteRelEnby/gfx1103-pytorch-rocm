# PyTorch ROCm for gfx1103 (AMD Radeon 780M / HawkPoint / Phoenix)

Build PyTorch from source with native gfx1103 GPU support. This is needed because AMD's official PyTorch wheels don't include gfx1103 in their build targets.

## Hardware

This is for AMD APUs with RDNA3 integrated graphics (gfx1103):

- Ryzen 7040 series (Phoenix)
- Ryzen 8040 series (HawkPoint)
- Ryzen AI 300 series (Strix Point) — check your actual GFX IP, some are gfx1150/1151

The iGPU shows up as "Radeon 780M" or similar. Verify with:

```bash
rocminfo 2>/dev/null | grep gfx || cat /sys/class/drm/card*/device/ip_discovery/die/*/GC/*/major
```

## Current status

| What | Status |
|------|--------|
| PyTorch build with native gfx1103 kernels | Working |
| Element-wise GPU ops (add, mul, activations) | Working |
| GEMM (matrix multiply, linear layers) | Blocked — rocBLAS has no Tensile kernels for gfx1103 |
| Convolutions | Blocked — MIOpen has no precompiled database for gfx1103 |
| Full ML inference | Blocked on GEMM + conv |

**Bottom line:** The build works and PyTorch detects the GPU, but real ML workloads fail because AMD's math libraries (rocBLAS, MIOpen) don't ship precompiled kernels for gfx1103. This is an upstream AMD issue — see [Tracking](#tracking-upstream) below.

## Why not HSA_OVERRIDE_GFX_VERSION?

The usual workaround for unsupported AMD GPUs is to set `HSA_OVERRIDE_GFX_VERSION` to trick the runtime into using kernels compiled for a similar architecture.

**Don't do this on gfx1103.** We tested both options:

- `HSA_OVERRIDE_GFX_VERSION=11.0.0` (gfx1100) — causes GPU page faults. The ISA differences between gfx1100 and gfx1103 are too significant.
- `HSA_OVERRIDE_GFX_VERSION=11.0.2` (gfx1102) — causes full system hard locks requiring power cycle.

Native compilation is the only viable path.

## Build

Requirements: Docker (or Podman).

```bash
git clone https://github.com/YOUR_USERNAME/gfx1103-pytorch-rocm.git
cd gfx1103-pytorch-rocm
chmod +x build.sh install-rocm-libs.sh
./build.sh
```

This builds PyTorch, torchvision, and torchaudio inside a container using ROCm 7.2 on Ubuntu 24.04. Takes 1-2 hours. Wheels are output to `wheels/`.

### Install the wheels

```bash
pip install --force-reinstall wheels/*.whl
```

### ROCm libraries on the host

The wheels link against ROCm shared libraries from the container. If you don't have ROCm installed on the host, extract them:

```bash
./install-rocm-libs.sh          # defaults to ./rocm-libs/
./install-rocm-libs.sh /opt/rocm-libs  # or pick a path

export LD_LIBRARY_PATH="/path/to/rocm-libs:$LD_LIBRARY_PATH"
```

## Build notes

- **Ubuntu 24.04 base** — required for GCC 13+. Ubuntu 22.04's GCC 11 can't compile bf16 intrinsics (`__truncsfbf2` undefined).
- **USE_KINETO=0** — disabled because the profiling subsystem has `-Werror` failures with unused parameters in ROCm headers.
- **Hipify step** — the Dockerfile runs `python tools/amd_build/build_amd.py` explicitly before building. This converts CUDA sources to HIP.
- **MAX_JOBS=8** — adjust based on your RAM. Each compilation job uses ~2GB.

## Tracking upstream

These are the PRs and issues needed for gfx1103 to work out of the box:

| Issue | What | Status |
|-------|------|--------|
| [pytorch/pytorch#179653](https://github.com/pytorch/pytorch/pull/179653) | Add gfx1103 to PyTorch wheel build arch list | Pending review |
| [ROCm/rocm-libraries#6320](https://github.com/ROCm/rocm-libraries/issues/6320) | rocBLAS Tensile kernel support for gfx1103 | Open |
| [ROCm/rocm-libraries#6335](https://github.com/ROCm/rocm-libraries/issues/6335) | MIOpen precompiled convolution databases for gfx1103 | Open |

Once rocBLAS and MIOpen ship gfx1103 support, and the PyTorch PR merges, standard `pip install torch --index-url https://download.pytorch.org/whl/rocm7.2` should just work.

## This repo becomes unnecessary when...

All three upstream issues above are resolved. At that point, the official PyTorch ROCm wheels will include gfx1103 and the math libraries will have the right precompiled kernels. This repo exists to bridge the gap.

## License

[WTFPL](LICENSE)
