#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

IMAGE_NAME="${IMAGE_NAME:-litegs:1.0}"
CONTAINER_NAME="${CONTAINER_NAME:-litegs}"
WORKDIR="/workspace/LiteGS"
DATASET_DIR="${DATASET_DIR:-${HOME}/dataset}"
OUTPUT_DIR="${OUTPUT_DIR:-${HOME}/output/litegs}"

DOCKER="${DOCKER:-docker}"
if ! command -v "${DOCKER}" >/dev/null 2>&1; then
    echo "Error: ${DOCKER} is not installed." >&2
    exit 1
fi

if ! "${DOCKER}" image inspect "${IMAGE_NAME}" >/dev/null 2>&1; then
    echo "Image ${IMAGE_NAME} not found. Building it first..."
    "${SCRIPT_DIR}/build.sh" "${IMAGE_NAME}"
fi

mkdir -p "${OUTPUT_DIR}"

DOCKER_ARGS=(
    --rm
    --gpus all
    --name "${CONTAINER_NAME}"
    --shm-size=16g
    --cap-add=CAP_SYS_ADMIN

    -v "${REPO_ROOT}:${WORKDIR}"
    -v "${DATASET_DIR}:/datasets"
    -v "${OUTPUT_DIR}:${WORKDIR}/output"
    -v "${SCRIPT_DIR}/entrypoint.sh:/usr/local/bin/litegs-entrypoint.sh:ro"
    --entrypoint /usr/local/bin/litegs-entrypoint.sh
    -w "${WORKDIR}"
)

if [[ -t 0 && -t 1 ]]; then
    DOCKER_ARGS+=(-it)
fi

# Pass an optional command through to the container; otherwise entrypoint.sh starts a shell.
exec "${DOCKER}" run "${DOCKER_ARGS[@]}" "${IMAGE_NAME}" "$@"
