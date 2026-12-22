#!/usr/bin/env bash
set -euo pipefail

echo "=== LiteGS container ==="

if command -v nvidia-smi >/dev/null 2>&1; then
    nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv,noheader || true
else
    echo "Warning: nvidia-smi not found (is the container running with --gpus all?)" >&2
fi

if command -v python >/dev/null 2>&1; then
    echo "Python: $(python --version 2>&1)"
    if python -c "import torch" >/dev/null 2>&1; then
        python - <<'PY'
import torch
print(f"PyTorch: {torch.__version__}")
print(f"CUDA available: {torch.cuda.is_available()}")
if torch.cuda.is_available():
    print(f"CUDA device: {torch.cuda.get_device_name(0)}")
    for module in ("simple_knn", "fused_ssim", "litegs_fused"):
        try:
            __import__(module)
            print(f"{module}: OK")
        except Exception as exc:
            print(f"{module}: FAILED ({exc})")
PY
    fi
fi

echo "Workspace: $(pwd)"
echo "========================"

if [[ $# -gt 0 ]]; then
    exec "$@"
fi

exec /bin/bash
