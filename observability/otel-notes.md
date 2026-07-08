# Instrumentation OpenTelemetry de l'API (Lab 45)

## Option sans modifier le code (auto-instrumentation Node.js)

1. Ajouter les dépendances :
   ```bash
   npm install @opentelemetry/api @opentelemetry/auto-instrumentations-node
   ```
2. Variables d'environnement à injecter dans le Deployment :
   ```yaml
   env:
     - { name: OTEL_SERVICE_NAME, value: notes-api }
     - { name: OTEL_TRACES_EXPORTER, value: otlp }
     - { name: OTEL_EXPORTER_OTLP_ENDPOINT, value: "http://jaeger.tracing:4318" }
     - { name: NODE_OPTIONS, value: "--require @opentelemetry/auto-instrumentations-node/register" }
   ```
3. Redéployer et générer du trafic, puis ouvrir l'UI Jaeger (port 16686).

## Vérification
- UI Jaeger → service `notes-api` → une trace par requête, avec les spans
  HTTP (Express) et PostgreSQL (pg).
