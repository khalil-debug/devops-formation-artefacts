#!/usr/bin/env bash
# 01 — Provisionnement des 10 VMs de formation (fdo-*) par clonage du template 9000.
# À exécuter sur l'hôte Proxmox (root). Idempotent. Pré-requis : clé publique dans
# /root/fdo_ed25519.pub et template 9000 (voir 00-build-template.sh).
set -euo pipefail

PUBKEY=/root/fdo_ed25519.pub
GW=192.168.222.254

declare -A NAME CORE MEM DISK
VMIDS=(200 201 202 203 210 211 212 221 222 230)
NAME[200]=fdo-bastion;    CORE[200]=2; MEM[200]=4096; DISK[200]=40G
NAME[201]=fdo-git;        CORE[201]=4; MEM[201]=8192; DISK[201]=80G
NAME[202]=fdo-jenkins;    CORE[202]=2; MEM[202]=4096; DISK[202]=40G
NAME[203]=fdo-docker;     CORE[203]=2; MEM[203]=4096; DISK[203]=50G
NAME[210]=fdo-k8s-server; CORE[210]=2; MEM[210]=4096; DISK[210]=40G
NAME[211]=fdo-k8s-agent1; CORE[211]=2; MEM[211]=6144; DISK[211]=50G
NAME[212]=fdo-k8s-agent2; CORE[212]=2; MEM[212]=6144; DISK[212]=50G
NAME[221]=fdo-target1;    CORE[221]=1; MEM[221]=2048; DISK[221]=20G
NAME[222]=fdo-target2;    CORE[222]=1; MEM[222]=2048; DISK[222]=20G
NAME[230]=fdo-vault;      CORE[230]=2; MEM[230]=4096; DISK[230]=30G

for id in "${VMIDS[@]}"; do
  if qm status "$id" >/dev/null 2>&1; then echo "VM $id existe déjà, skip"; continue; fi
  octet=${id: -3:3}
  qm clone 9000 "$id" --name "${NAME[$id]}" --full --storage local-lvm
  qm set "$id" --cores "${CORE[$id]}" --memory "${MEM[$id]}" --cpu host
  qm resize "$id" scsi0 "${DISK[$id]}"
  qm set "$id" --ipconfig0 "ip=192.168.222.${octet}/24,gw=${GW}" \
    --nameserver "8.8.8.8 1.1.1.1" --searchdomain lab.local \
    --ciuser devops --cipassword Pass1234 --sshkeys "$PUBKEY" \
    --agent enabled=1 --tags formation-devops
  qm start "$id"
  echo "VM $id (${NAME[$id]}) -> 192.168.222.${octet}"
done
echo "Provisionnement terminé."
