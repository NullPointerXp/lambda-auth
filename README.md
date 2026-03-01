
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

---

## O que é este projeto?

Este projeto é o **ponto de entrada** de toda a aplicação SIAES. Nenhuma requisição chega diretamente ao sistema — tudo passa por aqui primeiro.

Ele é composto por:

- **API Gateway** — a "porta da frente". Recebe todas as requisições dos usuários e decide para onde enviar.
- **Lambda Authenticate** — uma função serverless que faz o login. Recebe CPF e senha, verifica no banco de dados e devolve um token JWT.
- **Lambda JWT Authorizer** — um "segurança na porta". Antes de encaminhar qualquer requisição para o sistema principal, verifica se o token JWT é válido.
- **VPC Link** — um túnel privado que conecta o API Gateway ao sistema principal (app-siaes) rodando no Kubernetes, sem expor nada à internet.

Toda a infraestrutura é provisionada com **Terraform** e o deploy do código é feito automaticamente pelo **GitHub Actions**.

---

## Como funciona?

### 1. Login (rota pública)

O usuário envia CPF e senha para o API Gateway. A Lambda consulta o banco de dados, verifica a senha e retorna um token JWT.

```
Usuário
  │  POST /authenticate { cpf, password }
  ▼
API Gateway
  │
  ▼
Lambda Authenticate ──── VPC ──── RDS PostgreSQL (tabela users)
  │
  │  1. Busca o usuário pelo CPF
  │  2. Verifica a senha com BCrypt
  │  3. Gera token JWT (subject = login do usuário, issuer = siaes-api)
  ▼
Token JWT (resposta)
```

### 2. Acessando o sistema (rotas protegidas)

Com o token em mãos, o usuário faz requisições para qualquer endpoint. O API Gateway intercepta, chama o Lambda Authorizer para validar o token, e só então encaminha para o app-siaes via túnel privado (VPC Link).

```
Usuário (com token)
  │  GET /service-orders  +  Authorization: Bearer <token>
  ▼
API Gateway
  │
  ├── Lambda Authorizer ── Token válido?
  │                            │
  │                       Sim ─┘
  ▼
VPC Link (túnel privado)
  │
  ▼
ALB interno ──── EKS (app-siaes)
```

Se o token for inválido ou ausente, o API Gateway retorna `403 Forbidden` sem nem chegar ao app-siaes.

### Diagrama completo

```
                         ┌──────────────────────────────────────────────────────────┐
                         │                     AWS Cloud                            │
                         │                                                          │
   Usuário ──────────>  API Gateway HTTP                                            │
                         │    │                                                     │
                         │    ├── POST /authenticate ──> Lambda Authenticate ──┐    │
                         │    │                              (login)           │    │
                         │    │                                                │    │
                         │    │                                          RDS PostgreSQL
                         │    │                                          (banco compartilhado
                         │    │                                           com o app-siaes)
                         │    │                                                     │
                         │    └── ANY /* ──> Lambda Authorizer                      │
                         │                    (valida JWT)                           │
                         │                        │                                 │
                         │                   Token OK?                              │
                         │                    ↓ Sim                                 │
                         │              VPC Link (privado)                          │
                         │                    ↓                                     │
                         │              ALB interno                                 │
                         │                    ↓                                     │
                         │              EKS (app-siaes)                             │
                         │                                                          │
                         └──────────────────────────────────────────────────────────┘
```

---

## Compatibilidade de tokens

Os tokens gerados pela Lambda são **100% compatíveis** com o Spring Security do app-siaes. Ambos usam:

| Propriedade | Lambda | App-siaes |
|---|---|---|
| Algoritmo | HMAC256 | HMAC256 |
| Secret | `JWT_SECRET` (env var) | `api.security.token.secret` (mesmo valor) |
| Issuer | `siaes-api` | `siaes-api` |
| Subject | `login` do usuário | `login` do usuário |
| Claim `role` | Sim | Sim |
| Claim `login` | Sim | Sim |

Quando a requisição chega ao app-siaes pelo VPC Link, o Spring Security valida o token normalmente e autentica o usuário com suas permissões (ADMIN, COLLABORATOR, CLIENT).

---

## Pre-requisitos

| Ferramenta | Versão | Para que serve |
|---|---|---|
| Java | 17 | Compilar o código das Lambdas |
| Maven | 3.x | Gerenciar dependências e build |
| AWS CLI | 2.x | Comunicar com a AWS |
| Terraform | >= 1.0 | Provisionar a infraestrutura |

Os projetos abaixo precisam estar provisionados **antes**:

1. **infra-app** — VPC, subnets e cluster EKS
2. **infra-db** — banco de dados PostgreSQL (RDS)
3. **app-siaes** — a aplicação precisa estar rodando no EKS com o Ingress criado (o ALB precisa existir)

> **Ordem de deploy:** `infra-app` → `infra-db` → `app-siaes` → `lambda-auth`

---

## Estrutura do projeto

```
lambda-auth/
├── src/main/java/br/com/challenge/
│   ├── auth/                          # Lambda de autenticação (login)
│   │   ├── AuthHandler.java           # Recebe CPF+senha, consulta DB, retorna JWT
│   │   ├── CpfValidator.java          # Validação de CPF
│   │   ├── DbClientRepository.java    # Consulta banco + verificação BCrypt
│   │   ├── JsonAuthentication.java    # Parse do JSON de entrada
│   │   └── JwtService.java            # Geração de tokens JWT
│   └── authorizer/                    # Lambda de autorização (valida tokens)
│       ├── App.java                   # Verifica se o JWT é válido
│       └── TokenExtractor.java        # Extrai token do header Authorization
│
├── infra/
│   ├── modules/                       # Módulos Terraform reutilizáveis
│   │   ├── lambda/                    # Cria uma função Lambda
│   │   ├── api-gateway/               # Cria API Gateway com rotas, authorizer e VPC Link
│   │   ├── s3-artifacts/              # Cria o bucket S3 para o JAR
│   │   └── iam-lambda/                # Cria permissões (IAM Role) das Lambdas
│   └── environments/
│       └── prod/                      # Configuração de produção
│           ├── main.tf                # Composição dos módulos + remote states
│           ├── variables.tf           # Variáveis de entrada
│           ├── outputs.tf             # Valores exportados (URL da API, ARNs)
│           ├── backend.tf             # State remoto (S3)
│           └── terraform.tfvars.example
│
└── .github/workflows/
    └── deploy.yml                     # CI/CD automático
```

---

## Como as informações são compartilhadas

O Terraform resolve tudo automaticamente via **remote state** e **data sources**, sem nenhum passo manual:

```
infra-app (VPC, EKS)              infra-db (RDS)                lambda-auth
       │                                │                            │
       │  Remote state:                 │  Remote state:             │
       ├─ subnets privadas ────────────>├─ endereço do banco ──────>│
       ├─ security group do cluster ──>│├─ porta do banco ─────────>│
       ├─ nome do cluster ────────────>│├─ nome do banco ──────────>│
       │                                ├─ security group do RDS ──>│
       │                                                             │
       │  Data source (aws_lb):                                      │
       │  O ALB do app-siaes é encontrado                           │
       │  automaticamente pelas tags que o                           │
       │  Load Balancer Controller aplica ─────────────────────────>│
```

---

## Deploy

### 1. Provisionar a infraestrutura (primeira vez)

```bash
cd infra/environments/prod

# Copie o exemplo e preencha com seus valores
cp terraform.tfvars.example terraform.tfvars
```

Edite `terraform.tfvars` com:
- `jwt_secret` — segredo JWT (deve ser o **mesmo** usado no app-siaes)
- `db_password` — senha do banco de dados

> Todos os demais dados (host do banco, subnets, security groups, URL do ALB) são obtidos automaticamente.

```bash
terraform init
terraform plan     # Revise o que será criado
terraform apply    # Aplique
```

Ao final, o Terraform exibe a URL da API:

```
Outputs:

api_url = "https://xxxxxxxxxx.execute-api.us-east-1.amazonaws.com/Prod"
```

### 2. Deploy do código (automático via CI/CD)

A cada push na branch `main`, o GitHub Actions:

1. Roda os testes (`mvn verify`)
2. Compila o JAR (`mvn clean package`)
3. Envia o JAR para o S3
4. Atualiza as duas Lambdas com o novo código

GitHub Secrets necessários:

| Secret | Descrição |
|---|---|
| `AWS_REGION` | Região AWS (ex: `us-east-1`) |
| `AWS_ACCESS_KEY_ID` | Chave de acesso AWS |
| `AWS_SECRET_ACCESS_KEY` | Chave secreta AWS |

### 3. Deploy manual (opcional)

```bash
mvn clean package

aws s3 cp target/lambda-auth-1.0-SNAPSHOT.jar s3://lambda-auth-artifacts/prod/lambda-auth.jar

aws lambda update-function-code --function-name lambda-auth-authenticate \
  --s3-bucket lambda-auth-artifacts --s3-key prod/lambda-auth.jar

aws lambda update-function-code --function-name lambda-auth-jwt-authorizer \
  --s3-bucket lambda-auth-artifacts --s3-key prod/lambda-auth.jar
```

---

## Testando

Use a URL do output `api_url`.

### Login

```bash
curl -X POST https://xxxxxxxxxx.execute-api.us-east-1.amazonaws.com/Prod/authenticate \
  -H "Content-Type: application/json" \
  -d '{"cpf": "12345678909", "password": "suaSenha"}'
```

Resposta (sucesso):

```json
{
  "authorized": true,
  "message": "Cliente autenticado com sucesso",
  "token": "eyJhbGciOiJIUzI1NiIs..."
}
```

### Acessando endpoints protegidos

Com o token, acesse qualquer endpoint do app-siaes através do API Gateway:

```bash
curl https://xxxxxxxxxx.execute-api.us-east-1.amazonaws.com/Prod/service-orders \
  -H "Authorization: Bearer eyJhbGciOiJIUzI1NiIs..."
```

A requisição é validada pelo Lambda Authorizer e encaminhada automaticamente para o app-siaes no EKS.

---

## Recursos criados pelo Terraform

| Recurso | Nome | O que faz |
|---|---|---|
| S3 Bucket | `lambda-auth-artifacts` | Armazena o JAR das Lambdas |
| IAM Role | `lambda-auth-lambda-role` | Permissões (logs, VPC, S3) |
| Lambda | `lambda-auth-authenticate` | Login: CPF+senha → JWT |
| Lambda | `lambda-auth-jwt-authorizer` | Valida tokens JWT |
| API Gateway | `lambda-auth-api` | Ponto de entrada de todas as requisições |
| Authorizer | `jwt-authorizer` | Conecta a Lambda de autorização ao API Gateway |
| VPC Link | `lambda-auth-api-vpc-link` | Túnel privado entre API Gateway e ALB do EKS |
| Rota | `POST /authenticate` | Endpoint de login (pública) |
| Rota | `ANY /{proxy+}` | Encaminha tudo para o app-siaes (protegida pelo authorizer) |
