FROM nvidia/cuda:12.6.1-runtime-ubuntu22.04

ENV DEBIAN_FRONTEND=noninteractive
ENV PYTHONUNBUFFERED=1
ENV PIP_NO_CACHE_DIR=1
ENV PIP_BREAK_SYSTEM_PACKAGES=1

# --- NVIDIA Container Toolkit (requerido por Vast para CDI injection) ---
RUN apt-get update && apt-get install -y --no-install-recommends \
    gnupg ca-certificates curl && \
    curl -fsSL https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2204/x86_64/3a9ab4f6c5f7c2b18e77e1b0b7f3c4d5a1e6f9c.pub | apt-key add - && \
    echo "deb https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2204/x86_64/ /" > /etc/apt/sources.list.d/cuda.list && \
    apt-get update && \
    apt-get install -y nvidia-container-toolkit && \
    nvidia-ctk runtime configure --runtime=docker && \
    rm -rf /var/lib/apt/lists/*

ENV DEBIAN_FRONTEND=noninteractive
ENV PYTHONUNBUFFERED=1
ENV PIP_NO_CACHE_DIR=1
ENV PIP_BREAK_SYSTEM_PACKAGES=1

# --- System deps ---
RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 python3-pip python3-dev \
    git git-lfs wget curl ffmpeg bc \
    libgl1 libglib2.0-0 libsm6 libxext6 libxrender-dev \
    openssh-server \
    rclone \
    && ln -sf /usr/bin/python3 /usr/bin/python \
    && ln -sf /usr/bin/pip3 /usr/bin/pip \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /root/.ssh \
    && chmod 700 /root/.ssh

# --- SSH public keys (Rafael's key for remote access) ---
COPY authorized_keys /root/.ssh/authorized_keys
RUN chmod 600 /root/.ssh/authorized_keys

# --- FileBrowser (descarga directa) ---
ARCH=$(dpkg --print-architecture) && \
    curl -fsSL https://github.com/filebrowser/filebrowser/releases/download/v2.27.0/linux-amd64-filebrowser.tar.gz | tar -xzf - -C /usr/local/bin

# --- Jupyter ---
RUN pip install jupyterlab

# --- PyTorch with CUDA 12.6 support for RTX 5090 (sm_90/sm_120 Blackwell) ---
RUN pip install --pre torch torchvision torchaudio \
    --index-url https://download.pytorch.org/whl/cu126

# --- ComfyUI ---
ARG CACHE_DATE
WORKDIR /workspace
RUN git clone --depth 1 https://github.com/comfyanonymous/ComfyUI.git
WORKDIR /workspace/ComfyUI
RUN pip install -r requirements.txt

# --- Custom Nodes ---
WORKDIR /workspace/ComfyUI/custom_nodes
RUN git clone --depth 1 https://github.com/ltdrdata/ComfyUI-Manager.git && \
    git clone --depth 1 https://github.com/MoonGoblinDev/Civicomfy.git && \
    git clone --depth 1 https://github.com/kijai/ComfyUI-KJNodes.git && \
    git clone --depth 1 https://github.com/ltdrdata/ComfyUI-Impact-Pack.git && \
    git clone --depth 1 https://github.com/pythongosssss/ComfyUI-Custom-Scripts.git && \
    git clone --depth 1 https://github.com/yolain/ComfyUI-Easy-Use.git && \
    git clone --depth 1 https://github.com/Kosinkadink/ComfyUI-VideoHelperSuite.git && \
    git clone --depth 1 https://github.com/ssitu/ComfyUI_UltimateSDUpscale.git && \
    git clone --depth 1 https://github.com/jags111/efficiency-nodes-comfyui.git && \
    git clone --depth 1 https://github.com/rgthree/rgthree-comfy.git && \
    git clone --depth 1 https://github.com/1038lab/ComfyUI-QwenVL.git && \
    git clone --depth 1 https://github.com/huchukato/ComfyUI-QwenVL-Mod.git && \
    git clone --depth 1 https://github.com/MadiatorLabs/ComfyUI-RunpodDirect.git

# --- Dependencias de custom nodes ---
RUN for dir in /workspace/ComfyUI/custom_nodes/*/; do \
        [ -f "$dir/requirements.txt" ] && \
        pip install -r "$dir/requirements.txt" || true; \
    done

# --- KB Tools custom node ---
COPY comfyui-kb-tools/ /workspace/ComfyUI/custom_nodes/comfyui-kb-tools/
RUN chmod +x /workspace/ComfyUI/custom_nodes/comfyui-kb-tools/scripts/*.sh

# --- Script de inicio ---
COPY start.sh /start.sh
RUN chmod +x /start.sh

EXPOSE 8188 8888 8080
CMD ["/start.sh"]
