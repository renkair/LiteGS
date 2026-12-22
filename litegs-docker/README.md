# LiteGS Docker

Docker setup modeled after `FastGS/fastgs-docker`.

## Build

```bash
./litegs-docker/build.sh
```

The image is tagged `litegs:1.0` by default. CUDA extensions are compiled as
`sm_90` PTX so they also run on newer GPUs (for example RTX 50-series / sm_120)
via JIT. Override the target architecture if needed:

```bash
CUDA_ARCHITECTURES="89" ./litegs-docker/build.sh litegs:1.0
```

## Run

```bash
./litegs-docker/run.sh
```

Defaults:

- Repository mounted at `/workspace/LiteGS`
- `DATASET_DIR` (default `~/dataset`) mounted at `/datasets`
- `OUTPUT_DIR` (default `~/output/litegs`) mounted at `/workspace/LiteGS/output`
- Container name `litegs`, image `litegs:1.0`

Pass a command directly if you do not need an interactive shell:

```bash
./litegs-docker/run.sh python example_train.py \
  --sh_degree 3 \
  -s /datasets/mipnerf360/bicycle \
  -i images_4 \
  -m output/bicycle
```

You can also override paths or names:

```bash
IMAGE_NAME=litegs:1.0 \
DATASET_DIR=/path/to/datasets \
OUTPUT_DIR=~/output/litegs \
./litegs-docker/run.sh
```

## Smoke test

```bash
./litegs-docker/run.sh python -c "import torch, simple_knn, fused_ssim, litegs_fused; print(torch.cuda.get_device_name(0))"
```

## Training time

At the end of training LiteGS prints the elapsed training time:

```text
output/bicycle takes: 295.9399573802948
```

You can also measure total wall-clock time (including container startup and
scene loading) from the host:

```bash
/usr/bin/time -f 'WALL_SECONDS=%e' ./litegs-docker/run.sh python example_train.py \
  --sh_degree 3 \
  -s /datasets/mipnerf360/bicycle \
  -i images_4 \
  -m output/bicycle_bench
```

Measured on the RTX 5070 Ti Laptop GPU (12 GB) with default arguments
(30,000 iterations): **~296 s** of training, **~320 s** wall time. This matches
the default `example_train.py` settings; the faster numbers in the main README
use the aggressive ~10k-iteration configuration in `scripts/full_eval_aggressive.py`.

## Profiling with Nsight Compute (`ncu`)

`ncu` is already available in the image at `/usr/local/cuda/bin/ncu`. The
container needs `--cap-add=CAP_SYS_ADMIN` (already included by `run.sh`).

Profile a few key LiteGS kernels from one training epoch:

```bash
./litegs-docker/run.sh env CUDA_VISIBLE_DEVICES=0 ncu \
  --set full \
  --kernel-name-base demangled \
  --kernel-name "regex:(raster_forward_kernel|raster_backward_kernel|duplicate_with_keys_kernel|tile_range_kernel|frustum_culling_aabb_kernel|activate_forward_kernel|activate_backward_kernel)" \
  --launch-skip 5 \
  --launch-count 10 \
  --force-overwrite \
  -o /workspace/LiteGS/output/ncu_litegs \
  python example_train.py \
    --sh_degree 3 \
    -s /datasets/mipnerf360/bicycle \
    -i images_4 \
    -m output/ncu_profile \
    --iterations 200
```

The report is written to the host as `~/output/litegs/ncu_litegs.ncu-rep`.
To profile only one kernel, narrow the regex (for example
`--kernel-name "regex:raster_forward_kernel"`) and use
`--launch-skip 2 --launch-count 1`.
