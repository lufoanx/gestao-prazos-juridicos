# 32 — Observabilidade com Grafana

O PrazoAI tem um **Grafana** próprio, no mesmo ambiente do Azure Container Apps, com o painel
**"API PrazoAI"**. Ele mostra a saúde da API, do site e do banco em produção usando as métricas que o
**Azure Monitor** já coleta. Não há agente nem biblioteca nova dentro da aplicação.

## 1. Como funciona

```
Navegador ──HTTPS──▶ Grafana (Container Apps, escala até zero)
                         │  identidade gerenciada (papel Monitoring Reader no grupo de recursos)
                         ▼
                   Azure Monitor ──▶ métricas de ca-prazoai-backend, ca-prazoai-frontend e do PostgreSQL
```

- **Sem senha para ler as métricas.** O contêiner do Grafana tem uma **identidade gerenciada**. O Azure
  entrega a ela um token temporário, que só pode **ler** o monitoramento do grupo de recursos do PrazoAI
  (papel `Monitoring Reader`). Não existe registro de aplicativo nem chave guardada.
- **Painel versionado no Git.** A fonte de dados e o painel vêm de `observabilidade/grafana/` e são
  carregados na inicialização (*provisioning*). Na interface, são só leitura: o que está no repositório é o que
  aparece.
- **Login obrigatório.** O acesso anônimo e o cadastro estão desligados. A senha do administrador é um *secret*
  do Container Apps, nunca fica na imagem nem no repositório.
- **Custo.** O Grafana tem mínimo de **0 réplicas**: sem uso, ele desliga sozinho e não consome créditos. O
  primeiro acesso depois de um tempo parado leva alguns segundos para ligar.

## 2. O painel "API PrazoAI"

| Seção | Gráficos | Métrica do Azure Monitor |
| --- | --- | --- |
| Visão geral da API | requisições, erros 5xx, tempo médio de resposta, réplicas | `Requests`, `ResponseTime`, `Replicas` |
| API (backend) | requisições por status (2xx/4xx/5xx), tempo por status, CPU e memória, reinícios | `Requests`, `ResponseTime`, `CpuPercentage`, `MemoryPercentage`, `RestartCount` |
| Site (frontend + BFF) | requisições por status, tempo de resposta | `Requests`, `ResponseTime` |
| Banco (PostgreSQL) | CPU e memória, conexões ativas, armazenamento usado | `cpu_percent`, `memory_percent`, `active_connections`, `storage_percent` |

Leitura rápida para a apresentação: **erros 5xx em zero**, **tempo médio baixo**, **1 réplica da API**
(escolha documentada no doc 29) e **banco com folga de CPU e armazenamento**.

## 3. Arquivos

| Arquivo | Papel |
| --- | --- |
| `observabilidade/grafana/Dockerfile` | imagem baseada em `grafana/grafana:13.2.1`, usuário não-root; configuração e painel pertencem ao root (o Grafana só lê) |
| `observabilidade/grafana/entrypoint.sh` | confere assinatura e nomes dos recursos e monta o painel (configuração inválida: não sobe) |
| `observabilidade/grafana/provisioning/datasources/azure-monitor.yaml` | Azure Monitor com identidade gerenciada (`azureAuthType: msi`) |
| `observabilidade/grafana/provisioning/dashboards/prazoai.yaml` | pasta "PrazoAI", só leitura |
| `observabilidade/grafana/dashboards/prazoai-api.json` | o painel (13 gráficos com consulta) |

Variáveis de ambiente do contêiner: `AZURE_SUBSCRIPTION_ID` (obrigatória), `PRAZOAI_RESOURCE_GROUP`
(padrão `rg-prazoai-prod`), `PRAZOAI_PG_RESOURCE_GROUP` e `PRAZOAI_PG_SERVER`, além de
`GF_SECURITY_ADMIN_PASSWORD=secretref:grafana-admin` e `GF_SERVER_ROOT_URL`.

## 4. Testes

- **CI (job `docker`)**: constrói a imagem e sobe o Grafana de verdade. Confere que o usuário não é root, que
  sem login a API do Grafana responde 401, que o painel "API PrazoAI" e a fonte de dados (`msi`, assinatura
  certa) foram provisionados com os 13 gráficos, que nenhum marcador ficou sem substituir e que, sem
  `AZURE_SUBSCRIPTION_ID`, o contêiner se recusa a subir (código 64).
- **Implantação**: o bloco do Cloud Shell executa **cada consulta do painel** contra o Azure Monitor
  pela API do Grafana e mostra `OK` ou o erro de cada gráfico.

## 5. Recriar do zero

1. A imagem `ghcr.io/lufoanx/prazoai-grafana:<sha>` é publicada pelo CI junto com as outras. O pacote
   precisa estar **público** no GitHub, como os outros dois.
2. No Cloud Shell: criar o Container App `ca-prazoai-grafana` no ambiente `cae-prazoai-std` (ingress
   externo na porta 3000, 0 a 1 réplica, identidade gerenciada do sistema, *secret* `grafana-admin`).
3. Dar à identidade o papel `Monitoring Reader` no grupo de recursos (e no do PostgreSQL, se for outro).
4. Abrir `https://<endereço do ca-prazoai-grafana>` e entrar como `admin`. O painel abre na tela inicial.
