
# Pós Tech FIAP - Tech Challenge - Grupo 17
## Lambda Auth + API Gateway (lambda-auth)

![Java](https://img.shields.io/badge/Java-17-orange)
![AWS Lambda](https://img.shields.io/badge/AWS-Lambda-yellow)
![Terraform](https://img.shields.io/badge/Terraform-IaC-blueviolet)
![API Gateway](https://img.shields.io/badge/AWS-API%20Gateway-blue)

<div align="center">

### 👨‍💼👩‍💼‍ Autores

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


Este repositório contém uma API Serverless na AWS usando:

- AWS Lambda (Java 17)
- API Gateway HTTP API
- Integração com PostgreSQL no RDS (rede privada)
- Infraestrutura provisionada via Terraform

---

## 🛠 Pré-requisitos

- Java 17
- Maven
- AWS CLI configurado (AWS Academy)
- Terraform

## ⚠️ Dependência IMPORTANTE

Antes de rodar este projeto, você precisa executar primeiro o repositório:

✅ `infra-db`

Isso porque a Lambda depende de parâmetros no SSM criados pelo infra-db, como:

- `/siaes/vpc/private_subnets`
- `/siaes/vpc/rds_sg_id`
- `/siaes/db_host`

Sem isso, a Lambda não sobe corretamente.

---


## 🚀 Deploy

### 1 - Build do JAR (Java)

Na raiz do projeto:
```
mvn clean package
```

Isso vai gerar o jar:
```
target/lambda-auth-1.0-SNAPSHOT.jar
```
### 2 - Subir infraestrutura da Lambda (Terraform)


Entre na pasta infra:
```
cd infra
terraform init
terraform plan
terraform apply
```
### 📌 O que o Terraform cria

* Upload do JAR para bucket S3
* 3 Lambdas:
    * `lambda-auth-authenticate` (É o motor principal do sistema, responsável pela lógica de negócio e validação de identidade.)
    * `lambda-auth-jwt-authorizer` (Responsável por interceptar as requisições, valida a assinatura do token JWT e verifica a expiração)
    * `lambda-db-init` (cria tabela popula registros para testes iniciais)
* API Gateway HTTP API
* Rota: `POST /authenticate`

## 🧪 Inicializar banco (criar tabela e dados para testes iniciais)

**Depois do apply, rode:**
```
aws lambda invoke `
--function-name lambda-db-init `
--payload "{}" `
--region us-east-1 `
--profile default `
response.json
```
para confirmar logs:
```
aws logs tail /aws/lambda/lambda-db-init --since 10m --follow --region us-east-1 --profile default
```
### Testando a Servless

Use a URL que o Terraform imprime em output exemplo:
```
https://xxxx.execute-api.us-east-1.amazonaws.com/Prod/authenticate
```
**Configuração**
```
Method: POST
URL: https://xxxx.execute-api.us-east-1.amazonaws.com/Prod/authenticate
Headers:
Content-Type: application/json
Body → JSON:
{
"cpf": "12345678909",
"password": "123"
}
```
## 🧱 Estrutura do projeto

```
lambda-auth/
├───infra
│   │   .terraform.lock.hcl
│   │   backend.tf
│   │   main.tf
│   │   outputs.tf
│   │   providers.tf
│   │   response.json
│   │   terraform.tfvars
│   │   variables.tf
│   │
│   └───.terraform
│           terraform.tfstate
├───src
    └───main
        ├───java
           └───br
              └───com
                  └───challenge
                      ├───auth
                      │       AuthHandler.java
                      │       CpfValidator.java
                      │       DbClientRepository.java
                      │       JsonAuthentication.java
                      │       JwtService.java
                      ├───authorizer
                      │       App.java
                      │       PolicyGenerator.java
                      │       TokenExtractor.java
                      │
                      ├───dbinit
                      │       DbInitHandler.java
                      │
                      └───events
                              auth-event.json
                              authorizer-event.json
```
# lambda-auth
