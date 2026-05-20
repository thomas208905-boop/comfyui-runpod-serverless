#!/usr/bin/env bash
set -e

echo "Preparing model links..."

mkdir -p /root/.insightface/models

if [ -d "/runpod-volume/models/insightface/models/buffalo_l" ]; then
  ln -sfn /runpod-volume/models/insightface/models/buffalo_l /root/.insightface/models/buffalo_l
fi

echo "Starting ComfyUI..."

cd /workspace/ComfyUI

python main.py \
  --listen 127.0.0.1 \
  --port 8188 \
  --disable-auto-launch \
  --extra-model-paths-config /workspace/ComfyUI/extra_model_paths.yaml &

COMFY_PID=$!

echo "ComfyUI PID: ${COMFY_PID}"

cd /workspace

echo "Starting RunPod handler..."
python /workspace/handler.py