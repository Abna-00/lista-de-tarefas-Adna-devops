# Sistema de Lista de Tarefas — DevOps, CI/CD e IaC

Projeto acadêmico de uma API REST para gerenciamento de tarefas, com práticas de DevOps, integração e entrega contínuas, containerização, infraestrutura como código e monitoramento operacional.

## Objetivos

- Implementar uma API REST com operações CRUD e testes automatizados.
- Automatizar verificações de qualidade, build, publicação e validação do deploy.
- Definir infraestrutura AWS de forma reproduzível com Terraform.
- Aplicar medidas básicas de segurança e observabilidade.

## Tecnologias

| Tecnologia | Versão / finalidade |
|---|---|
| Python | 3.12 |
| Flask | 3.0.3 |
| Gunicorn | 22.0.0 |
| Pytest | 8.3.2 |
| Pytest-cov | 5.0.0 |
| Flake8 | 7.1.1 |
| Terraform | 1.9.5 no pipeline |
| Docker e Docker Compose | Containerização e execução |
| Git, GitHub e GitHub Actions | Versionamento e CI/CD |
| GHCR | Registro de imagens |
| AWS | Infraestrutura definida em código |
| PowerShell e Bash | Automação operacional |

## Arquitetura

A API Flask recebe requisições HTTP e retorna respostas JSON. As tarefas são armazenadas em memória, em um dicionário Python. O Gunicorn executa a aplicação dentro do container com um worker e quatro threads. O ambiente local utiliza Docker Compose e disponibiliza a API em `http://localhost:5000`.

```mermaid
flowchart LR
    C[Cliente HTTP] --> D[Docker / Gunicorn]
    D --> A[API Flask]
    A --> M[Dados em memória]
```

## Estrutura do projeto

```text
todo-devops/
├── .github/workflows/ci.yml
├── app/
│   ├── __init__.py
│   └── main.py
├── scripts/
│   ├── deploy.ps1
│   ├── deploy.sh
│   └── stop.ps1
├── terraform/
│   ├── .terraform.lock.hcl
│   ├── main.tf
│   ├── outputs.tf
│   ├── variables.tf
│   └── versions.tf
├── tests/test_tasks.py
├── .dockerignore
├── .gitattributes
├── .gitignore
├── Dockerfile
├── docker-compose.yml
├── requirements.txt
├── requirements-dev.txt
├── setup.cfg
└── README.md
```

## Versionamento

O fluxo adotado utiliza `feature/*` para alterações, `develop` para integração e `main` para a versão estável. As alterações são integradas por Pull Requests, seguindo as regras de proteção configuradas no repositório.

```mermaid
flowchart LR
    F[feature/*] -->|Pull Request| D[develop]
    D -->|Pull Request| M[main]
```

## Integração e entrega contínuas

O workflow `.github/workflows/ci.yml` é acionado por pushes em `main`, `develop` e `feature/**`, e por Pull Requests destinados a `main` ou `develop`.

| Job | Responsabilidade |
|---|---|
| test | Instalar dependências, executar lint e testes com cobertura mínima de 80%, publicar relatório XML |
| docker | Construir imagem após aprovação dos testes |
| terraform | Verificar formatação, inicializar sem backend e validar configuração |
| cd | Publicar imagem no GHCR após aprovação dos três jobs anteriores, exclusivamente em push na main |
| deploy | Executar script de deploy com a imagem publicada, smoke test, coleta de evidências e encerramento |

```mermaid
flowchart TD
    A[Push ou Pull Request] --> B[Lint e testes]
    A --> C[Validar Terraform]
    B --> D[Build Docker]
    C --> E{Push na main e CI aprovada?}
    D --> E
    E -->|Sim| F[Publicar imagem no GHCR]
    E -->|Não| G[Sem publicação]
    F --> H[Deploy temporário]
    H --> I[Smoke test]
    I --> J[Coleta de evidências e encerramento]
```

A imagem é identificada pelo SHA do commit, no formato `ghcr.io/<proprietario>/<repositorio>:<sha>`. A autenticação usa o `GITHUB_TOKEN` disponibilizado pelo GitHub Actions, com permissões de escrita de pacotes no job de publicação e leitura no deploy.

O smoke test verifica `GET /health` (HTTP 200 e status `ok`), cria uma tarefa (HTTP 201) e confirma sua presença na listagem. O deploy ocorre no runner temporário do GitHub Actions, não em um servidor AWS permanente.

## Execução local

### Pré-requisitos

Git, Python 3.12 para execução direta e testes, Docker com Docker Compose para execução containerizada. No Windows, utilize PowerShell e mantenha o Docker Desktop em execução.

### Execução com Docker (recomendada)

Na raiz do projeto:

```powershell
.\scripts\deploy.ps1
docker compose ps
curl.exe -i http://localhost:5000/health
```

Para encerrar:

```powershell
.\scripts\stop.ps1
```

Alternativamente, utilize `docker compose up -d --build` e `docker compose down`.

### Execução direta com Python

Encerre primeiro o container caso esteja usando a porta 5000.

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements-dev.txt
python -m app.main
```

A execução direta é destinada ao desenvolvimento local.

## API REST

URL base: `http://localhost:5000`.

| Método | Rota | Descrição | Sucesso |
|---|---|---|---|
| GET | `/health` | Verificar saúde | 200 |
| POST | `/tasks` | Criar tarefa | 201 |
| GET | `/tasks` | Listar tarefas | 200 |
| GET | `/tasks?done=true` ou `?done=false` | Filtrar por conclusão | 200 |
| GET | `/tasks/{id}` | Consultar tarefa | 200 |
| PUT | `/tasks/{id}` | Atualizar campos | 200 |
| POST | `/tasks/{id}/complete` | Concluir tarefa | 200 |
| DELETE | `/tasks/{id}` | Excluir tarefa | 204 |

O campo `title` é obrigatório na criação e não pode ser vazio na atualização. `description` é opcional. O identificador é gerado automaticamente e a tarefa é criada com `done: false`. Títulos vazios retornam HTTP 400 e tarefas inexistentes retornam HTTP 404 nas operações por identificador.

### Exemplos no PowerShell

```powershell
$base = 'http://localhost:5000'
Invoke-RestMethod "$base/health"
$tarefa = Invoke-RestMethod -Method Post -Uri "$base/tasks" `
    -ContentType 'application/json' `
    -Body (@{title='Estudar DevOps'; description='Revisar CI/CD'} | ConvertTo-Json)
$id = $tarefa.id
Invoke-RestMethod "$base/tasks"
Invoke-RestMethod "$base/tasks/$id"
Invoke-RestMethod -Method Put -Uri "$base/tasks/$id" `
    -ContentType 'application/json' `
    -Body (@{title='Revisar DevOps'; done=$false} | ConvertTo-Json)
Invoke-RestMethod -Method Post -Uri "$base/tasks/$id/complete"
Invoke-RestMethod "$base/tasks?done=true"
Invoke-RestMethod -Method Delete -Uri "$base/tasks/$id"
```

## Testes e qualidade

Com o ambiente virtual ativo e as dependências de desenvolvimento instaladas:

```powershell
flake8 .
python -m pytest --cov=app --cov-report=term-missing --cov-report=xml --cov-fail-under=80
```

O pipeline exige cobertura mínima de 80% e disponibiliza `coverage.xml` no artefato `coverage-report`. Consulte o resultado da execução para conhecer a cobertura efetivamente alcançada.

## Infraestrutura como código (AWS)

O Terraform define VPC com DNS, Internet Gateway, sub-rede pública, tabela de rotas e associação, Security Group, instância EC2 com Amazon Linux 2023 e repositório ECR com configuração de verificação de imagens no push. O script de inicialização da EC2 instala e habilita o Docker.

O Security Group prevê HTTP na porta 80 e SSH na porta 22 limitado ao CIDR informado na variável `ssh_allowed_cidr`. O acesso HTTP está aberto no modelo atual; uma implantação real requer revisão das regras, TLS e configuração de exposição da aplicação.

Validação sem provisionamento:

```powershell
cd terraform
terraform fmt -check -recursive
terraform init -backend=false
terraform validate
cd ..
```

O pipeline não executa `terraform apply`. O provisionamento real exige credenciais AWS, revisão das variáveis, inicialização apropriada do backend e análise do plano. Pode gerar custos. A infraestrutura definida não realiza automaticamente o deploy da API na EC2 nem integra o ECR ao pipeline GHCR atual.

## Segurança e containerização

- Imagem base `python:3.12-slim`.
- Dependências de execução separadas das dependências de desenvolvimento.
- Processo executado com usuário não root `appuser`.
- Restrição `no-new-privileges:true`.
- Porta local publicada em `127.0.0.1:5000`.
- Exclusão de arquivos de ambiente, caches e estados Terraform conforme `.gitignore` e `.dockerignore`.
- Permissões específicas do token do pipeline.

Essas medidas não constituem uma auditoria completa de segurança. Não versione credenciais, arquivos de estado Terraform ou arquivos de variáveis contendo segredos.

## Monitoramento e evidências

```powershell
docker compose ps
docker compose logs --tail 50
docker stats --no-stream todo-devops-app
curl.exe -i http://localhost:5000/health
```

O container utiliza health check, política de reinicialização `unless-stopped` e rotação de logs JSON com até três arquivos de 10 MB cada. A política de reinicialização atua quando o processo encerra; um estado unhealthy isoladamente não garante reinício automático.

O workflow tenta coletar evidências mesmo em caso de falha e publica o artefato `deploy-evidencias` com:

- `deploy-status.txt`: estado dos serviços.
- `deploy-logs.txt`: logs do Docker Compose.
- `deploy-metrics.txt`: amostra de consumo de recursos.

O ambiente temporário é encerrado com `docker compose down`.

## Resultados e limitações

Nas verificações locais realizadas, o container apresentou estado `healthy`, os endpoints `/health` e `/tasks` responderam com HTTP 200 e a execução com usuário não root foi confirmada. Os scripts de encerramento e novo deploy foram executados com sucesso. A coleta de métricas permite observar CPU, memória e atividade do container, mas não representa um teste de carga.

O armazenamento em memória não é persistente. A API não possui autenticação ou autorização. A validação Terraform não comprova provisionamento AWS. O deploy automatizado atual é temporário.

## Melhorias futuras

- Persistência com banco de dados e validação mais rigorosa dos campos JSON.
- Autenticação, autorização e HTTPS.
- Análise automatizada de vulnerabilidades e atualização de dependências.
- Deploy permanente em nuvem com estratégia de rollback.
- Monitoramento contínuo, alertas e testes de carga.

