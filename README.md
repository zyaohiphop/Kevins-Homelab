# Kevin's Homelab 🚀

Welcome to my personal Homelab repository! This project documents a highly optimized, enterprise-grade smart home and NVR (Network Video Recorder) architecture.

## 🌟 Architecture Overview

The core philosophy of this homelab is **"High Availability & Hardware Isolation"**. Instead of bundling all services into a single Home Assistant instance, this architecture decouples the NVR processing from the smart home core, ensuring maximum stability.

### 🌐 Network Topology (The "Ceiling" of Home Wi-Fi)
*   **Core Router:** OpenWrt (Handles DHCP, NAT, and Transparent Proxy for global internet access).
*   **Wireless APs:** ASUS RT-AC5300 & RT-AC86U.
    *   Configured in **AP Mode** with **Gigabit Wired AiMesh Backhaul**.
    *   This completely offloads routing CPU overhead, allowing the ASUS routers to focus purely on RF (Radio Frequency) transmission and seamless roaming.
*   **Core Switch:** H3C Gigabit Switch (Handles all hard-wired servers, NVRs, and Gateways).

### 🖥️ Virtualization & Compute (ESXi 8.0)
*   **Host OS:** VMware ESXi 8.0 running on custom x86 hardware.
*   **Storage subsystem:** 2TB Seagate Mechanical Drive mapped directly to VMs using **RDM (Raw Device Mapping)** for zero-overhead, native I/O performance.

### 🏠 Smart Home Core
*   **Home Assistant (HA):** Running as a dedicated VM (`192.168.10.129`).
*   **Gateway:** Xiaomi Smart Multimode Gateway 1 (ZNDMWG03LM).
    *   Locked to firmware `1.4.5_0016` to preserve Telnet access.
    *   Statically bound to `192.168.10.30`.
    *   Locally integrated via `XiaomiGateway3` for lightning-fast Zigbee 3.0 and Bluetooth Mesh control.
*   **WebRTC Proxy:** `go2rtc` deployed inside HA to act as a lightweight stream splitter for IP cameras.

### 📹 The NVR Subsystem (The Star of the Show)
Running heavy video processing inside HA risks crashing the smart home. Therefore, the NVR is isolated:
*   **OS:** Ubuntu Server 24.04 (Minimal) running as a dedicated VM (`192.168.10.21`).
*   **NVR Engine:** **Frigate** (Deployed via Docker).
    *   Connects to the `go2rtc` proxy instead of directly to the camera, reducing camera connection overhead.
    *   Records 24/7 footage directly to the 2TB RDM physical drive.
    *   Integrated flawlessly back into HA via the Frigate HACS integration.
*   **Storage Access:** **Samba (SMB)** deployed on Ubuntu, allowing the 2TB NVR drive to be mounted as a network drive on Windows/Mac for direct `.mp4` file access.

## 🛠️ Deployment Scripts

This repository contains the exact automated scripts used to provision the environment from scratch.

*   `/esxi_scripts/`: Expect scripts used to auto-configure ESXi, generate `.vmx` files, map RDM physical drives, and manipulate VM power states via `vim-cmd`.
*   `/nvr_deploy/`: Shell scripts to auto-format 2TB drives, install Docker, deploy Frigate via `docker-compose`, and configure Samba sharing.

## 📝 License
This is a personal reference architecture, but feel free to fork and adapt it for your own homelab!
