#!/bin/bash

# 1. Update Frigate config to enable MQTT
sed -i 's/mqtt:/mqtt:\n  enabled: true\n  host: 192.168.10.21\n  port: 1883\n  topic_prefix: frigate/' /mnt/nvr_storage/frigate/config/config.yml
sed -i '/enabled: false/d' /mnt/nvr_storage/frigate/config/config.yml

# 2. Add Mosquitto to docker-compose.yml
cat << 'EOF' > /mnt/nvr_storage/docker-compose.yml
services:
  mqtt:
    image: eclipse-mosquitto:latest
    container_name: mosquitto
    restart: unless-stopped
    ports:
      - "1883:1883"
    volumes:
      - /mnt/nvr_storage/mosquitto/config:/mosquitto/config
      - /mnt/nvr_storage/mosquitto/data:/mosquitto/data
      - /mnt/nvr_storage/mosquitto/log:/mosquitto/log

  frigate:
    container_name: frigate
    privileged: true
    restart: unless-stopped
    image: ghcr.io/blakeblackshear/frigate:stable
    shm_size: "256mb"
    devices:
      - /dev/bus/usb:/dev/bus/usb
      - /dev/dri/renderD128
    volumes:
      - /etc/localtime:/etc/localtime:ro
      - /mnt/nvr_storage/frigate/config:/config
      - /mnt/nvr_storage/frigate/storage:/media/frigate
      - type: tmpfs
        target: /tmp/cache
        tmpfs:
          size: 1000000000
    ports:
      - "8971:8971"
      - "5000:5000"
      - "8554:8554"
      - "8555:8555/tcp"
      - "8555:8555/udp"
    depends_on:
      - mqtt
EOF

# 3. Create mosquitto config
mkdir -p /mnt/nvr_storage/mosquitto/config
cat << 'EOF' > /mnt/nvr_storage/mosquitto/config/mosquitto.conf
listener 1883
allow_anonymous true
persistence true
persistence_location /mosquitto/data/
log_dest file /mosquitto/log/mosquitto.log
EOF

# 4. Restart stack
cd /mnt/nvr_storage
docker compose up -d
