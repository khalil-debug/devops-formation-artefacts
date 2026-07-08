#!/usr/bin/env bash
# 50-observability.sh — Deploiement de la plateforme J6 sur le cluster k3s
# Composants : kube-prometheus-stack (Prometheus+Grafana+Alertmanager), Loki+Promtail,
#              Jaeger all-in-one, ArgoCD, Gatekeeper (OPA), MailHog.
# Exposition via Traefik (Ingress) en hostnames *.192.168.222.210.nip.io
# Idempotent (helm upgrade --install / kubectl apply). A lancer depuis le bastion.
set -u
export KUBECONFIG=/home/devops/.kube/config
NODE_IP=192.168.222.210
ok(){ echo "===== [OK] $* ====="; }
step(){ echo; echo "##### $* #####"; }

step "Helm repos"
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts >/dev/null 2>&1
helm repo add grafana https://grafana.github.io/helm-charts >/dev/null 2>&1
helm repo add argo https://argoproj.github.io/argo-helm >/dev/null 2>&1
helm repo update >/dev/null
ok "repos"

step "kube-prometheus-stack (namespace monitoring)"
helm upgrade --install kps prometheus-community/kube-prometheus-stack \
  -n monitoring --create-namespace \
  --set grafana.adminPassword=GrafanaLab.2026 \
  --set grafana.ingress.enabled=true \
  --set grafana.ingress.ingressClassName=traefik \
  --set grafana.ingress.hosts[0]=grafana.${NODE_IP}.nip.io \
  --set prometheus.prometheusSpec.retention=2d \
  --set prometheus.prometheusSpec.resources.requests.cpu=150m \
  --set prometheus.prometheusSpec.resources.requests.memory=400Mi \
  --set prometheus.prometheusSpec.resources.limits.memory=1300Mi \
  --set alertmanager.alertmanagerSpec.resources.requests.memory=48Mi \
  --timeout 12m --wait && ok "kube-prometheus-stack" || echo "[WARN] kps timeout/err"

step "Loki + Promtail (namespace monitoring)"
helm upgrade --install loki grafana/loki-stack -n monitoring \
  --set grafana.enabled=false \
  --set promtail.enabled=true \
  --set loki.persistence.enabled=false \
  --timeout 8m --wait && ok "loki" || echo "[WARN] loki timeout/err"

step "Jaeger all-in-one (namespace observability)"
kubectl create namespace observability --dry-run=client -o yaml | kubectl apply -f - >/dev/null
kubectl apply -f - <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: jaeger
  namespace: observability
  labels: { app: jaeger }
spec:
  replicas: 1
  selector: { matchLabels: { app: jaeger } }
  template:
    metadata:
      labels: { app: jaeger }
    spec:
      containers:
        - name: jaeger
          image: jaegertracing/all-in-one:1.57
          env:
            - { name: COLLECTOR_OTLP_ENABLED, value: "true" }
          ports:
            - { containerPort: 16686 }
            - { containerPort: 4317 }
            - { containerPort: 4318 }
          resources:
            requests: { memory: "128Mi", cpu: "50m" }
            limits: { memory: "512Mi" }
---
apiVersion: v1
kind: Service
metadata: { name: jaeger, namespace: observability }
spec:
  selector: { app: jaeger }
  ports:
    - { name: ui, port: 16686, targetPort: 16686 }
    - { name: otlp-grpc, port: 4317, targetPort: 4317 }
    - { name: otlp-http, port: 4318, targetPort: 4318 }
---
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: jaeger
  namespace: observability
spec:
  ingressClassName: traefik
  rules:
    - host: jaeger.192.168.222.210.nip.io
      http:
        paths:
          - path: /
            pathType: Prefix
            backend: { service: { name: jaeger, port: { number: 16686 } } }
EOF
ok "jaeger"

step "ArgoCD (namespace argocd)"
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f - >/dev/null
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml >/dev/null
echo "Attente du deploiement argocd-server..."
kubectl -n argocd rollout status deploy/argocd-server --timeout=300s || echo "[WARN] argocd-server pas pret"
kubectl -n argocd patch configmap argocd-cmd-params-cm --type merge -p '{"data":{"server.insecure":"true"}}' >/dev/null 2>&1
kubectl -n argocd rollout restart deploy/argocd-server >/dev/null 2>&1
kubectl apply -f - <<'EOF'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: argocd
  namespace: argocd
spec:
  ingressClassName: traefik
  rules:
    - host: argocd.192.168.222.210.nip.io
      http:
        paths:
          - path: /
            pathType: Prefix
            backend: { service: { name: argocd-server, port: { number: 80 } } }
EOF
ok "argocd"

step "Gatekeeper / OPA (namespace gatekeeper-system)"
kubectl apply -f https://raw.githubusercontent.com/open-policy-agent/gatekeeper/v3.17.0/deploy/gatekeeper.yaml >/dev/null && ok "gatekeeper" || echo "[WARN] gatekeeper err"

step "MailHog (namespace tools)"
kubectl create namespace tools --dry-run=client -o yaml | kubectl apply -f - >/dev/null
kubectl apply -f - <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata: { name: mailhog, namespace: tools, labels: { app: mailhog } }
spec:
  replicas: 1
  selector: { matchLabels: { app: mailhog } }
  template:
    metadata: { labels: { app: mailhog } }
    spec:
      containers:
        - name: mailhog
          image: mailhog/mailhog:v1.0.1
          ports:
            - { containerPort: 1025 }
            - { containerPort: 8025 }
          resources:
            requests: { memory: "32Mi", cpu: "20m" }
            limits: { memory: "128Mi" }
---
apiVersion: v1
kind: Service
metadata: { name: mailhog, namespace: tools }
spec:
  selector: { app: mailhog }
  ports:
    - { name: smtp, port: 1025, targetPort: 1025 }
    - { name: ui, port: 8025, targetPort: 8025 }
---
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata: { name: mailhog, namespace: tools }
spec:
  ingressClassName: traefik
  rules:
    - host: mailhog.192.168.222.210.nip.io
      http:
        paths:
          - path: /
            pathType: Prefix
            backend: { service: { name: mailhog, port: { number: 8025 } } }
EOF
ok "mailhog"

step "RECAP"
echo "Pods non-Ready (hors Completed) :"
kubectl get pods -A --no-headers | grep -vE 'Running|Completed' || echo "  (aucun)"
echo
echo "Ingress :"
kubectl get ingress -A --no-headers
echo "FINISHED_OBSERVABILITY"
