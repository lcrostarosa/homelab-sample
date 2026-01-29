# GPU Setup for Machine Learning

This guide covers GPU configuration for ML-accelerated services like Immich.

## Do You Need a GPU?

### Tradeoffs Comparison

| Factor | No GPU (CPU) | NVIDIA GPU | Intel QuickSync |
|--------|--------------|------------|-----------------|
| **Cost** | $0 | $100-500+ | $0 (if Intel CPU) |
| **Setup** | None | Moderate | Easy |
| **Power** | Low | High | Low |
| **Speed** | Slow | Very Fast | Fast |
| **Compatibility** | Universal | Limited | Intel only |
| **Noise** | Quiet | Loud (fan) | Quiet |
| **Maintenance** | None | Driver updates | Minimal |

### When to Use GPU

✅ **Use GPU if:**
- Large photo library (50,000+ photos)
- Frequent new uploads
- Want fast face recognition
- Running video transcoding
- Have spare GPU/power budget

❌ **Skip GPU if:**
- Small library (<10,000 photos)
- Raspberry Pi or low-power server
- Want simplicity
- Power-constrained environment
- Infrequent use

## NVIDIA GPU Setup

### 1. Install NVIDIA Drivers

```bash
# Ubuntu/Debian
sudo apt update
sudo apt install nvidia-driver-535  # or latest version

# Verify
nvidia-smi
```

### 2. Install NVIDIA Container Toolkit

```bash
# Add repository
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
curl -s -L https://nvidia.github.io/nvidia-docker/gpgkey | sudo apt-key add -
curl -s -L https://nvidia.github.io/nvidia-docker/$distribution/nvidia-docker.list | \
  sudo tee /etc/apt/sources.list.d/nvidia-docker.list

# Install
sudo apt update
sudo apt install nvidia-container-toolkit

# Configure Docker
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```

### 3. Verify GPU Access in Docker

```bash
docker run --rm --gpus all nvidia/cuda:12.0-base nvidia-smi
```

### 4. Configure Immich for NVIDIA

```bash
cd stacks/photos
docker compose --profile gpu-nvidia up -d
```

Or manually in docker-compose.yml:

```yaml
services:
  immich-machine-learning:
    image: ghcr.io/immich-app/immich-machine-learning:release-cuda
    deploy:
      resources:
        reservations:
          devices:
            - driver: nvidia
              count: 1
              capabilities: [gpu]
```

## Intel QuickSync (OpenVINO)

### 1. Verify Intel GPU

```bash
# Check for Intel GPU
ls /dev/dri
# Should show: card0  renderD128

# Check GPU details
sudo apt install intel-gpu-tools
intel_gpu_top
```

### 2. Configure Immich for Intel

```bash
cd stacks/photos
docker compose --profile gpu-intel up -d
```

Or manually:

```yaml
services:
  immich-machine-learning:
    image: ghcr.io/immich-app/immich-machine-learning:release-openvino
    devices:
      - /dev/dri:/dev/dri
```

### 3. Permissions

User must be in `render` and `video` groups:

```bash
sudo usermod -aG render,video $USER
# Log out and back in
```

## AMD GPU Setup

AMD ROCm support is experimental. Check Immich documentation for current status.

## Troubleshooting

### NVIDIA: "could not select device driver"

```bash
# Reinstall container toolkit
sudo apt remove nvidia-container-toolkit
sudo apt install nvidia-container-toolkit
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```

### NVIDIA: GPU not detected

```bash
# Check driver
nvidia-smi

# Check Docker runtime
docker info | grep -i runtime

# Verify nvidia runtime is default or specified
cat /etc/docker/daemon.json
```

### Intel: Permission denied

```bash
# Add user to groups
sudo usermod -aG render,video $USER

# Or run container with specific group
docker run --group-add video --device /dev/dri ...
```

### Performance Issues

1. **Check GPU utilization**
   ```bash
   # NVIDIA
   watch nvidia-smi
   
   # Intel
   intel_gpu_top
   ```

2. **Check container logs**
   ```bash
   docker logs immich-machine-learning
   ```

3. **Verify CUDA/OpenVINO**
   ```bash
   # In container
   docker exec -it immich-machine-learning python -c "import torch; print(torch.cuda.is_available())"
   ```

## Performance Benchmarks

Approximate times for processing 1000 photos:

| Hardware | Face Detection | Object Recognition | Total |
|----------|---------------|-------------------|-------|
| CPU (4 core) | 45 min | 60 min | ~2 hours |
| Intel i5 (QuickSync) | 15 min | 20 min | ~35 min |
| NVIDIA GTX 1060 | 8 min | 10 min | ~18 min |
| NVIDIA RTX 3060 | 3 min | 4 min | ~7 min |

*Results vary based on photo resolution and system configuration.*

## Power Consumption

Idle vs. active power draw:

| GPU | Idle | Active ML | Annual Cost* |
|-----|------|-----------|--------------|
| None (CPU only) | 0W | +50W | ~$0 |
| GTX 1060 | 10W | +120W | ~$15 |
| RTX 3060 | 15W | +170W | ~$25 |
| Intel QuickSync | 5W | +25W | ~$5 |

*Estimated at $0.12/kWh, 4 hours active/day*

## Multi-GPU Setup

For multiple GPUs (e.g., one for ML, one for transcoding):

```yaml
services:
  immich-ml:
    deploy:
      resources:
        reservations:
          devices:
            - driver: nvidia
              device_ids: ['0']  # First GPU
              capabilities: [gpu]
  
  plex:
    deploy:
      resources:
        reservations:
          devices:
            - driver: nvidia
              device_ids: ['1']  # Second GPU
              capabilities: [gpu]
```

## Resources

- [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/)
- [Immich ML Documentation](https://immich.app/docs/features/ml-hardware-acceleration)
- [Intel OpenVINO](https://docs.openvino.ai/)
