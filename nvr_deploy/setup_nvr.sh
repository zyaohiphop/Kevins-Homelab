#!/bin/bash
set -e

# 1. Format and mount the 2TB drive
echo "Formatting 2TB drive (sdb)..."
apt-get update && apt-get install -y parted
parted -s /dev/sdb mklabel gpt
parted -s /dev/sdb mkpart primary ext4 0% 100%
mkfs.ext4 -F /dev/sdb1

mkdir -p /mnt/nvr_storage
echo "/dev/sdb1 /mnt/nvr_storage ext4 defaults 0 2" >> /etc/fstab
mount -a

# 2. Install Docker
echo "Installing Docker..."
apt-get update
apt-get install -y ca-certificates curl gnupg lsb-release
mkdir -p /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
  $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null
apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

# 3. Create NVR Environment (Frigate)
echo "Setting up Frigate..."
mkdir -p /mnt/nvr_storage/frigate/config
mkdir -p /mnt/nvr_storage/frigate/storage

cat << 'EOF' > /mnt/nvr_storage/frigate/config/config.yml
mqtt:
  enabled: false

cameras:
  ezviz:
    ffmpeg:
      inputs:
        - path: rtsp://192.168.10.129:8554/ezviz_camera
          roles:
            - record
            - detect
    detect:
      enabled: false
    record:
      enabled: true
      retain:
        days: 30
        mode: all
EOF

cat << 'EOF' > /mnt/nvr_storage/docker-compose.yml
version: "3.9"
services:
  frigate:
    container_name: frigate
    privileged: true # this may not be necessary for all setups
    restart: unless-stopped
    image: ghcr.io/blakeblackshear/frigate:stable
    shm_size: "64mb" # update for your cameras based on calculation above
    devices:
      - /dev/bus/usb:/dev/bus/usb # Passes the USB Coral, needs to be modified for other versions
      - /dev/dri/renderD128 # For intel hwaccel, needs to be updated for your hardware
    volumes:
      - /etc/localtime:/etc/localtime:ro
      - /mnt/nvr_storage/frigate/config:/config
      - /mnt/nvr_storage/frigate/storage:/media/frigate
      - type: tmpfs # Optional: 1GB of memory, reduces SSD/SD Card wear
        target: /tmp/cache
        tmpfs:
          size: 1000000000
    ports:
      - "8971:8971"
      - "5000:5000" # Internal unauthenticated access. Expose carefully.
      - "8554:8554" # RTSP feeds
      - "8555:8555/tcp" # WebRTC over tcp
      - "8555:8555/udp" # WebRTC over udp
EOF

cd /mnt/nvr_storage
docker compose up -d

echo "Done!"
