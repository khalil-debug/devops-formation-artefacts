#!/usr/bin/env bash
# 00 — Construction du template Ubuntu 24.04 cloud-init (VMID 9000)
# À exécuter sur l'hôte Proxmox (root). Idempotent.
set -euo pipefail

IMG=/var/lib/vz/template/iso/noble-server-cloudimg-amd64.img
URL=https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img

if [ ! -f "$IMG" ]; then
  echo "Téléchargement de l'image cloud Ubuntu 24.04..."
  wget -q -O "$IMG" "$URL"
fi

if qm status 9000 >/dev/null 2>&1; then
  echo "Template 9000 déjà présent."
  exit 0
fi

qm create 9000 --name ubuntu-2404-cloud --memory 2048 --cores 2 --cpu host \
  --net0 virtio,bridge=vmbr0 --scsihw virtio-scsi-single --ostype l26 --machine q35
qm set 9000 --scsi0 local-lvm:0,import-from="$IMG"
qm set 9000 --ide2 local-lvm:cloudinit
qm set 9000 --boot order=scsi0
qm set 9000 --serial0 socket --vga serial0
qm set 9000 --agent enabled=1
qm template 9000
echo "Template 9000 (ubuntu-2404-cloud) créé."
