# Grafana do PrazoAI (doc 32): painel "API PrazoAI" lendo as métricas do Azure Monitor (Container Apps e
# PostgreSQL) com a IDENTIDADE GERENCIADA do próprio contêiner — sem senha nem registro de aplicativo.
# Nada de segredo na imagem: a senha do administrador entra em execução (secret do Container Apps).
FROM grafana/grafana:13.2.1

ENV GF_AZURE_MANAGED_IDENTITY_ENABLED=true \
    GF_AUTH_ANONYMOUS_ENABLED=false \
    GF_AUTH_DISABLE_SIGNOUT_MENU=false \
    GF_USERS_ALLOW_SIGN_UP=false \
    GF_USERS_ALLOW_ORG_CREATE=false \
    GF_SECURITY_DISABLE_GRAVATAR=true \
    GF_SECURITY_COOKIE_SECURE=true \
    GF_SECURITY_COOKIE_SAMESITE=strict \
    GF_ANALYTICS_REPORTING_ENABLED=false \
    GF_ANALYTICS_CHECK_FOR_UPDATES=false \
    GF_ANALYTICS_CHECK_FOR_PLUGIN_UPDATES=false \
    GF_NEWS_NEWS_FEED_ENABLED=false \
    GF_PLUGINS_PREINSTALL_DISABLED=true \
    GF_DASHBOARDS_DEFAULT_HOME_DASHBOARD_PATH=/var/lib/grafana/prazoai-dashboards/prazoai-api.json

# Configuração, modelo do painel e script pertencem ao root: o Grafana (usuário 472) só LÊ e executa,
# não consegue alterá-los. O painel final é gerado na inicialização em /var/lib/grafana (pasta do Grafana).
COPY provisioning/datasources/azure-monitor.yaml /etc/grafana/provisioning/datasources/azure-monitor.yaml
COPY provisioning/dashboards/prazoai.yaml /etc/grafana/provisioning/dashboards/prazoai.yaml
COPY dashboards/prazoai-api.json /usr/share/prazoai/prazoai-api.json
COPY entrypoint.sh /usr/share/prazoai/entrypoint.sh

USER 472
ENTRYPOINT ["/usr/share/prazoai/entrypoint.sh"]
