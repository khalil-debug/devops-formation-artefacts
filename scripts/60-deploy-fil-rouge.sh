#!/usr/bin/env bash
# =============================================================================
# 60-deploy-fil-rouge.sh — Déploiement de l'app fil rouge « DevOps Notes » sur k3s
# (C7 de la phase CONFIG). À exécuter depuis le bastion (KUBECONFIG configuré).
#
# Pré-requis :
#   - Cluster k3s 3 nœuds Ready (Traefik) — voir 30-k3s.yml
#   - Registry GitLab accessible en HTTP : 192.168.222.201:5050 (registries.yaml
#     déployé sur chaque nœud k3s — voir 60-k3s-registry.yml)
#   - Image poussée : 192.168.222.201:5050/root/devops-notes/api:1.0
#   - Chart Helm dans ./helm, manifeste Postgres dans ./k8s/fil-rouge-postgres.yaml
# =============================================================================
set -euo pipefail

NS=fil-rouge
HOST=notes.192.168.222.210.nip.io
REGISTRY_IMAGE=192.168.222.201:5050/root/devops-notes/api
TAG=1.0
HELM_DIR="${1:-./helm}"
PG_MANIFEST="${2:-./k8s/fil-rouge-postgres.yaml}"

echo "==> Namespace ${NS}"
kubectl create namespace "${NS}" --dry-run=client -o yaml | kubectl apply -f -

echo "==> PostgreSQL (StatefulSet + ConfigMap init.sql + Service)"
kubectl apply -f "${PG_MANIFEST}"
kubectl -n "${NS}" rollout status statefulset/notes-db --timeout=180s

echo "==> API (Helm) — image tirée du registry GitLab"
helm upgrade --install notes "${HELM_DIR}" -n "${NS}" \
  --set image.repository="${REGISTRY_IMAGE}" \
  --set image.tag="${TAG}" \
  --set ingress.host="${HOST}" \
  --set config.DB_HOST=notes-db \
  --set secret.DB_PASSWORD=notes
kubectl -n "${NS}" rollout status deploy/notes-api --timeout=180s

echo "==> Validation bout-en-bout"
curl -fsS "http://${HOST}/readyz" && echo
curl -fsS -X POST "http://${HOST}/api/notes" \
  -H 'Content-Type: application/json' \
  -d '{"content":"Note de validation du deploiement"}' && echo
echo "GET /api/notes :"
curl -fsS "http://${HOST}/api/notes" && echo

echo "==> OK — app fil rouge disponible sur http://${HOST}"
