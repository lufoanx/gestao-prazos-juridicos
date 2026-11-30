#!/bin/sh
# Monta o painel do PrazoAI com a assinatura e os nomes dos recursos do Azure (variáveis de ambiente,
# conferidas antes de usar) e inicia o Grafana. Configuração inválida: não sobe (código 64).
set -eu

TEMPLATE="${PRAZOAI_DASHBOARD_TEMPLATE:-/usr/share/prazoai/prazoai-api.json}"
OUT_DIR="${PRAZOAI_DASHBOARD_DIR:-/var/lib/grafana/prazoai-dashboards}"
GRAFANA_START="${PRAZOAI_GRAFANA_START:-/run.sh}"

SUBSCRIPTION="${AZURE_SUBSCRIPTION_ID:-}"
RESOURCE_GROUP="${PRAZOAI_RESOURCE_GROUP:-rg-prazoai-prod}"
PG_RESOURCE_GROUP="${PRAZOAI_PG_RESOURCE_GROUP:-$RESOURCE_GROUP}"
PG_SERVER="${PRAZOAI_PG_SERVER:-pg-prazoai-lucas2026}"

fail() { echo "Configuração inválida do Grafana do PrazoAI: $1" >&2; exit 64; }
matches() { printf '%s' "$1" | grep -Eq "$2"; }

UUID='^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'
NAME='^[A-Za-z0-9._()-]{1,90}$'
matches "$SUBSCRIPTION" "$UUID" || fail "AZURE_SUBSCRIPTION_ID ausente ou fora do formato (ID da assinatura)"
matches "$RESOURCE_GROUP" "$NAME" || fail "PRAZOAI_RESOURCE_GROUP inválido"
matches "$PG_RESOURCE_GROUP" "$NAME" || fail "PRAZOAI_PG_RESOURCE_GROUP inválido"
matches "$PG_SERVER" "$NAME" || fail "PRAZOAI_PG_SERVER inválido"

mkdir -p "$OUT_DIR"
sed -e "s/__SUBSCRIPTION_ID__/$SUBSCRIPTION/g" \
    -e "s/__RESOURCE_GROUP__/$RESOURCE_GROUP/g" \
    -e "s/__PG_RESOURCE_GROUP__/$PG_RESOURCE_GROUP/g" \
    -e "s/__PG_SERVER__/$PG_SERVER/g" \
    "$TEMPLATE" > "$OUT_DIR/prazoai-api.json"

exec "$GRAFANA_START" "$@"
