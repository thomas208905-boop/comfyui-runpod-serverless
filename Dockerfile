FROM nvidia/cuda:12.8.0-cudnn-devel-ubuntu24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV PYTHONUNBUFFERED=1
ENV PIP_NO_CACHE_DIR=1

WORKDIR /workspace

RUN apt-get update && apt-get install -y --no-install-recommends \
    python3.12 \
    python3.12-dev \
    python3.12-venv \
    python3-pip \
    git \
    git-lfs \
    wget \
    curl \
    aria2 \
    ffmpeg \
    libgl1 \
    libglib2.0-0 \
    libsm6 \
    libxext6 \
    libxrender1 \
    build-essential \
    cmake \
    ninja-build \
    pkg-config \
    && rm -rf /var/lib/apt/lists/*

RUN ln -sf /usr/bin/python3.12 /usr/bin/python && \
    ln -sf /usr/bin/pip3 /usr/bin/pip

# Install PyTorch 2.8 CUDA 12.8
RUN pip install --break-system-packages \
    torch==2.8.0 \
    torchvision \
    torchaudio \
    --index-url https://download.pytorch.org/whl/cu128

# Install RunPod SDK
RUN pip install --break-system-packages runpod requests websocket-client

# Clone ComfyUI
RUN git clone https://github.com/comfyanonymous/ComfyUI.git /workspace/ComfyUI

WORKDIR /workspace/ComfyUI

# Install ComfyUI base dependencies
RUN pip install --break-system-packages -r requirements.txt

# Install ComfyUI Manager
RUN git clone https://github.com/ltdrdata/ComfyUI-Manager.git custom_nodes/ComfyUI-Manager

# ----------------------------
# Custom Nodes
# ----------------------------

# Video Helper Suite
RUN git clone https://github.com/Kosinkadink/ComfyUI-VideoHelperSuite.git custom_nodes/ComfyUI-VideoHelperSuite

# ComfyUI Essentials
RUN git clone https://github.com/cubiq/ComfyUI_essentials.git custom_nodes/ComfyUI_essentials

# IPAdapter Plus
RUN git clone https://github.com/cubiq/ComfyUI_IPAdapter_plus.git custom_nodes/ComfyUI_IPAdapter_plus

# KJNodes
RUN git clone https://github.com/kijai/ComfyUI-KJNodes.git custom_nodes/ComfyUI-KJNodes

# Impact Pack
RUN git clone https://github.com/ltdrdata/ComfyUI-Impact-Pack.git custom_nodes/ComfyUI-Impact-Pack

# RMBG
RUN git clone https://github.com/1038lab/ComfyUI-RMBG.git custom_nodes/ComfyUI-RMBG

# ReActor
RUN git clone https://github.com/Gourieff/ComfyUI-ReActor.git custom_nodes/ComfyUI-ReActor

# GGUF
RUN git clone https://github.com/city96/ComfyUI-GGUF.git custom_nodes/ComfyUI-GGUF

# Frame Interpolation
RUN git clone https://github.com/Fannovel16/ComfyUI-Frame-Interpolation.git custom_nodes/ComfyUI-Frame-Interpolation

# InsightFace dependencies
RUN pip install --break-system-packages insightface onnxruntime-gpu opencv-python-headless

# Install custom nodes requirements.txt
RUN set -eux; \
    for req in custom_nodes/*/requirements.txt; do \
        echo "Installing $req"; \
        pip install --break-system-packages -r "$req" || true; \
    done

# Common supplementary dependencies
RUN pip install --break-system-packages \
    accelerate \
    transformers \
    diffusers \
    safetensors \
    sentencepiece \
    protobuf \
    einops \
    timm \
    huggingface_hub \
    imageio \
    imageio-ffmpeg \
    moviepy \
    av \
    scipy \
    scikit-image \
    matplotlib \
    pandas \
    numpy \
    pillow \
    tqdm \
    xformers \
    spandrel \
    ultralytics \
    transparent-background \
    rembg[gpu] \
    llama-cpp-python

# Copy model path config
COPY extra_model_paths.yaml /workspace/ComfyUI/extra_model_paths.yaml

# Copy Serverless handler
COPY handler.py /workspace/handler.py
COPY start.sh /workspace/start.sh

RUN chmod +x /workspace/start.sh

WORKDIR /workspace

CMD ["/workspace/start.sh"]