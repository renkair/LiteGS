


```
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