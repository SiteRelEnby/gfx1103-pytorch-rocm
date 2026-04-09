FROM rocm/dev-ubuntu-24.04:7.2.1-complete

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y \
    python3-dev python3-venv cmake ninja-build git curl \
    && rm -rf /var/lib/apt/lists/*

# Use a venv to avoid system pip conflicts
RUN python3 -m venv /buildenv
ENV PATH="/buildenv/bin:$PATH"

RUN pip install --upgrade pip setuptools wheel

# Install build deps
RUN pip install \
    pyyaml typing_extensions six \
    cmake ninja numpy sympy filelock jinja2 networkx requests

# Clone PyTorch - full submodules needed for hipify
RUN git clone --depth 1 --recurse-submodules --shallow-submodules \
    https://github.com/pytorch/pytorch.git /pytorch

WORKDIR /pytorch

# Build only gfx1103 — much faster than all arches
ENV PYTORCH_ROCM_ARCH=gfx1103
ENV USE_ROCM=1
ENV USE_CUDA=0
ENV USE_NINJA=1
ENV USE_KINETO=0
ENV MAX_JOBS=8
ENV BUILD_TEST=0

# Hipify CUDA sources to HIP before building
RUN python tools/amd_build/build_amd.py

RUN python setup.py bdist_wheel

# Also build torchvision and torchaudio
RUN pip install /pytorch/dist/*.whl

RUN git clone --depth 1 https://github.com/pytorch/vision.git /vision \
    && cd /vision && python setup.py bdist_wheel

RUN git clone --depth 1 https://github.com/pytorch/audio.git /audio \
    && cd /audio && python setup.py bdist_wheel

# Collect wheels
RUN mkdir /wheels && cp /pytorch/dist/*.whl /vision/dist/*.whl /audio/dist/*.whl /wheels/
