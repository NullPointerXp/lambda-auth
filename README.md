
# Pos Tech FIAP - Tech Challenge - Grupo 17
## Lambda Auth + API Gateway (lambda-auth)

![Java](https://img.shields.io/badge/Java-17-orange)
![AWS Lambda](https://img.shields.io/badge/AWS-Lambda-yellow)
![Terraform](https://img.shields.io/badge/Terraform-IaC-blueviolet)
![API Gateway](https://img.shields.io/badge/AWS-API%20Gateway-blue)

<div align="center">

### Autores

![](https://img.shields.io/badge/RM367742-Douglas%20Andrade%20Severa-blue)
<br>
![](https://img.shields.io/badge/RM367169-Edmar%20Dias%20Santos-blue)
<br>
![](https://img.shields.io/badge/RM362288-Felipe%20Martines%20Kurjata-blue)
<br>
![](https://img.shields.io/badge/RM368027-Maximiliano%20Provença%20de%20Andrade-blue)
<br>
![](https://img.shields.io/badge/RM367946-Vinícius%20Louzada%20Valente-blue)

</div>

API Serverless na AWS composta por:

- **AWS Lambda** (Java 17) - 2 funções para autenticação e autorização JWT
- **API Gateway HTTP API** - Endpoint REST para autenticação
- **PostgreSQL no RDS** - Autentica diretamente na tabela `users` do app-siaes
- **Terraform** - Infraestrutura como código com arquitetura modular

---

## Pre-requisitos

- Java 17
- Maven
- AWS CLI configurado
- Terraform >= 1.0
- Projetos `infra-app` e `infra-db` já provisionados (a Lambda depende da VPC e do RDS)

---

## Arquitetura da Infraestrutura

A infraestrutura segue o padrão **modular** com separação por ambientes, baseado no projeto `infra-app`. As dependências entre projetos são resolvidas via `terraform_remote_state`, eliminando a necessidade de SSM Parameter Store.

### Estrutura de Diretórios

```
infra/
├── modules/                          # Módulos reutilizáveis
│   ├── lambda/                       # Módulo genérico para funções Lambda
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── api-gateway/                  # Módulo para API Gateway HTTP API
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── s3-artifacts/                 # Módulo para bucket S3 + upload de artefatos
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── iam-lambda/                   # Módulo para IAM Role de execução Lambda
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
└── environments/                     # Configurações por ambiente
    └── prod/                         # Ambiente de produção
        ├── backend.tf                # Backend S3 para state remoto
        ├── main.tf                   # Composição dos módulos + remote states
        ├── variables.tf              # Declaração de variáveis
        ├── outputs.tf                # Outputs do ambiente
        └── terraform.tfvars.example  # Exemplo de valores das variáveis
```

### Dependências entre Projetos (Remote State)

O `lambda-auth` lê o state remoto de dois outros projetos para obter valores de rede e banco de dados automaticamente:

```
infra-app                     infra-db                      lambda-auth
(VPC, EKS, ECR)              (RDS PostgreSQL)              (Lambdas, API GW)
     │                             │                             │
     │  terraform_remote_state     │  terraform_remote_state     │
     ├────────────────────────────>├────────────────────────────>│
     │                             │                             │
     │  Outputs lidos:             │  Outputs lidos:             │
     │  - private_subnets ─────────┼───────────────────────────> │ subnet_ids (VPC config)
     │  - vpc_id ──────────────────┼───────────────────────────> │ (referência)
     │                             │  - rds_security_group_id ──>│ security_group_ids
     │                             │  - rds_address ────────────>│ DB_HOST
     │                             │  - rds_port ───────────────>│ DB_PORT
     │                             │  - rds_database_name ──────>│ DB_NAME
```

| Remote State | Bucket S3 | Key | Dados obtidos |
|---|---|---|---|
| `infra-app` | `tf-state-backend-siaes` | `siaes/prod/terraform.tfstate` | VPC ID, subnets privadas |
| `infra-db` | `tfstate-infra-db` | `terraform-state/rds-db-prod.tfstate` | SG do RDS, host, porta, nome do banco |

### Módulos

#### `modules/lambda`

Módulo genérico que cria uma função AWS Lambda. Utilizado 2 vezes no ambiente `prod` com configurações diferentes.

| Variável | Descrição | Obrigatória |
|---|---|---|
| `function_name` | Nome da função Lambda | Sim |
| `handler` | Handler (classe::método) | Sim |
| `role_arn` | ARN da IAM Role | Sim |
| `s3_bucket` | Bucket S3 com o artefato | Sim |
| `s3_key` | Key do artefato no S3 | Sim |
| `source_code_hash` | Hash para forçar atualização | Sim |
| `runtime` | Runtime (default: `java17`) | Não |
| `timeout` | Timeout em segundos (default: `20`) | Não |
| `memory_size` | Memória em MB (default: `512`) | Não |
| `vpc_config` | Config de VPC com `security_group_ids` e `subnet_ids` | Não |
| `environment_variables` | Mapa de variáveis de ambiente | Não |
| `tags` | Tags do recurso | Não |

#### `modules/api-gateway`

Módulo que cria um API Gateway HTTP API com stage e rotas integradas a Lambdas.

| Variável | Descrição | Obrigatória |
|---|---|---|
| `api_name` | Nome da API Gateway | Sim |
| `routes` | Mapa de rotas (route_key, lambda_invoke_arn, lambda_function_name) | Sim |
| `stage_name` | Nome do stage (default: `Prod`) | Não |
| `tags` | Tags do recurso | Não |

#### `modules/s3-artifacts`

Módulo que cria um bucket S3 e faz upload do artefato (JAR). O bucket é criado automaticamente com nome único por account ID.

| Variável | Descrição | Obrigatória |
|---|---|---|
| `bucket_name` | Nome do bucket S3 | Sim |
| `artifact_key` | Key (caminho) do artefato no bucket | Sim |
| `artifact_source` | Caminho local do artefato para upload | Sim |
| `tags` | Tags do recurso | Não |

#### `modules/iam-lambda`

Módulo que cria a IAM execution role para as Lambdas com as policies necessárias (CloudWatch Logs, VPC access, S3 read).

| Variável | Descrição | Obrigatória |
|---|---|---|
| `role_name` | Nome da IAM Role | Sim |
| `s3_bucket_arn` | ARN do bucket S3 para permissão de leitura | Sim |
| `enable_vpc_access` | Habilitar acesso VPC/ENI (default: `true`) | Não |
| `tags` | Tags do recurso | Não |

### Recursos Provisionados (Ambiente Prod)

| Recurso | Nome | Descrição |
|---|---|---|
| S3 Bucket | `lambda-auth-artifacts-{account_id}` | Bucket para artefatos (JAR) |
| IAM Role | `lambda-auth-lambda-role` | Execution role com permissões VPC + S3 + CloudWatch |
| Lambda | `lambda-auth-jwt-authorizer` | Valida assinatura e expiração do token JWT |
| Lambda | `lambda-auth-authenticate` | Autentica via CPF+senha contra tabela `users` do app-siaes (BCrypt) |
| API Gateway | `lambda-auth-api` | HTTP API com stage `Prod` |
| Rota | `POST /authenticate` | Endpoint de autenticação integrado à Lambda authenticate |

### Diagrama de Fluxo

```
Cliente
  │
  ▼
API Gateway (HTTP API)
  │  POST /authenticate { cpf, password }
  ▼
Lambda: authenticate ──── VPC ──── RDS PostgreSQL (tabela users)
  │                    (subnets do infra-app)  (config do infra-db)
  │  1. SELECT password, role FROM users WHERE document = ?
  │  2. BCrypt.checkpw(password, hashedPassword)
  │  3. Gera JWT com claims: cpf, role
  ▼
JWT Token (resposta)

---

Lambda: jwt-authorizer (usada por outros serviços para validar tokens)
```

---

## Deploy

A infraestrutura e o codigo sao gerenciados separadamente:

- **Terraform** cuida da infraestrutura (Lambda, API Gateway, IAM, S3 bucket, etc.)
- **GitHub Actions** cuida do deploy de codigo (build JAR, upload S3, atualiza Lambda)

### 1. Infraestrutura (primeira vez)

Configurar variaveis:

```bash
cd infra/environments/prod
cp terraform.tfvars.example terraform.tfvars
```

Edite `terraform.tfvars` com as credenciais sensiveis (`jwt_secret`, `db_password`). Os dados de rede e banco sao obtidos automaticamente via `terraform_remote_state`.

> **Ordem de deploy obrigatoria:** `infra-app` -> `infra-db` -> `lambda-auth`

Provisionar:

```bash
terraform init
terraform plan
terraform apply
```

### 2. Deploy de codigo (CI/CD)

A cada push na branch `main`, o GitHub Actions executa automaticamente:

1. **tests** - Roda `mvn verify`
2. **build-and-deploy** - Build do JAR, upload para S3, atualiza as Lambdas

O workflow precisa dos seguintes **GitHub Secrets**:

| Secret | Descricao |
|---|---|
| `AWS_REGION` | Regiao AWS (ex: `us-east-1`) |
| `AWS_ACCESS_KEY_ID` | Access key da conta AWS |
| `AWS_SECRET_ACCESS_KEY` | Secret key da conta AWS |

### 3. Deploy manual (opcional)

Se precisar fazer deploy sem CI/CD:

```bash
mvn clean package
aws s3 cp target/lambda-auth-1.0-SNAPSHOT.jar s3://lambda-auth-artifacts/prod/lambda-auth.jar
aws lambda update-function-code --function-name lambda-auth-authenticate --s3-bucket lambda-auth-artifacts --s3-key prod/lambda-auth.jar
aws lambda update-function-code --function-name lambda-auth-jwt-authorizer --s3-bucket lambda-auth-artifacts --s3-key prod/lambda-auth.jar
```

---

## Testando a API

Use a URL que o Terraform imprime no output `api_url`:

```
POST https://xxxx.execute-api.us-east-1.amazonaws.com/Prod/authenticate
Content-Type: application/json

{
  "cpf": "12345678909",
  "password": "suaSenha"
}
```

A Lambda consulta a tabela `users` do app-siaes pelo campo `document` (CPF) e valida a senha com BCrypt. Se autenticado, retorna um JWT com as claims `cpf` e `role`.

---

## Estrutura do Codigo Java

```
src/main/java/br/com/challenge/
├── auth/
│   ├── AuthHandler.java          # Handler principal de autenticação
│   ├── CpfValidator.java         # Validação de CPF
│   ├── DbClientRepository.java   # Consulta tabela users + verificação BCrypt
│   ├── JsonAuthentication.java   # Parse do JSON de entrada
│   └── JwtService.java           # Geração de tokens JWT (issuer: siaes-api)
├── authorizer/
│   ├── App.java                  # Handler do JWT Authorizer
│   ├── PolicyGenerator.java      # Geração de policies IAM
│   └── TokenExtractor.java       # Extração do token do header
└── events/
    ├── auth-event.json           # Evento de teste para autenticação
    └── authorizer-event.json     # Evento de teste para o authorizer
```
