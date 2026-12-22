# CUDA development environment
FROM nvidia/cuda:12.8.1-devel-ubuntu22.04

ENV DEBIAN_FRONTEND=noninteractive
ENV PYTHONUNBUFFERED=1
ENV CUDA_HOME=/usr/local/cuda
ENV FORCE_CUDA=1

# System dependencies
RUN apt-get update && apt-get install -y \
    python3.10 \
    python3.10-dev \
    python3-pip \
    git \
    build-essential \
    cmake \
    ninja-build \
    wget \
    libgl1 \
    libglib2.0-0 \
    libgomp1 \
    && rm -rf /var/lib/apt/lists/*

# Make Python 3.10 the default
RUN ln -sf /usr/bin/python3.10 /usr/bin/python && \
    ln -sf /usr/bin/pip3 /usr/bin/pip

WORKDIR /workspace/LiteGS

# Install PyTorch with CUDA 12.8 support
RUN python -m pip install --no-cache-dir --upgrade pip setuptools wheel

RUN python -m pip install --no-cache-dir \
    torch==2.7.1 \
    torchvision==0.22.1 \
    torchaudio==2.7.1 \
    --index-url https://download.pytorch.org/whl/cu128

# Python dependencies (requirement.txt plus extras used by the reference setup)
COPY requirement.txt ./
RUN python -m pip install --no-cache-dir -r requirement.txt \
    && python -m pip install --no-cache-dir \
    ninja \
    scipy \
    lpips \
    websockets

# Allow overriding the target architecture at build time, e.g.
# docker build --build-arg CUDA_ARCHITECTURES="89" ...
ARG CUDA_ARCHITECTURES="90+PTX"
ENV CUDA_ARCHITECTURES=${CUDA_ARCHITECTURES}

# Compile CUDA extensions as sm_90 PTX for compatibility with RTX 50-series
# (native sm_120 builds have a known illegal memory access issue).
ENV TORCH_CUDA_ARCH_LIST="9.0+PTX"

COPY . .

# fused_ssim's setup.py only understands numeric CUDA_ARCHITECTURES and emits
# code=sm_<arch>. Teach it to emit PTX for a "+PTX" suffix so the extension also
# works on newer GPUs such as sm_120 via JIT compilation.
RUN python - <<'PY'
from pathlib import Path

path = Path("litegs/submodules/fused_ssim/setup.py")
source = path.read_text()
old = '                    compiler_args["nvcc"].append(f"-gencode=arch=compute_{arch},code=sm_{arch}")'
new = '''                    if arch.endswith("+PTX"):
                        arch = arch[:-4]
                        compiler_args["nvcc"].append(f"-gencode=arch=compute_{arch},code=compute_{arch}")
                    else:
                        compiler_args["nvcc"].append(f"-gencode=arch=compute_{arch},code=sm_{arch}")'''
if old not in source:
    raise SystemExit("Could not patch fused_ssim/setup.py: expected line not found")
path.write_text(source.replace(old, new, 1))
PY

# Install LiteGS CUDA extensions
RUN python -m pip install --no-build-isolation \
    ./litegs/submodules/simple-knn

RUN python -m pip install --no-build-isolation \
    ./litegs/submodules/fused_ssim

RUN python -m pip install --no-build-isolation \
    ./litegs/submodules/gaussian_raster

CMD ["/bin/bash"]
