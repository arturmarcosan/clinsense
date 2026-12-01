# ClinSense - AF34 (Caminho B: LocalStack + Docker Compose)

Maua · oferente FitClub · paciente anomalo P924. Dados sinteticos.

## Como rodar
Precisa de Docker, Terraform, Python 3.10+, DuckDB CLI e openssl.

    ./scripts/up.sh
    terraform -chdir=terraform init
    terraform -chdir=terraform apply
    python3 -m venv .venv && . .venv/bin/activate && pip install -r requirements.txt

Em 3 terminais (em cada um: `. .venv/bin/activate; set -a; . ./.env; set +a`):

    python bridge/bridge_frio.py
    python bridge/bridge_quente.py
    python simulador/simulador.py

Evidencias:

    docker compose exec localstack awslocal logs filter-log-events --log-group-name /aws/lambda/clinsense_detector --query 'events[].message' --output text | grep ALERTA | tail -8
    docker compose exec localstack awslocal dynamodb scan --table-name clinsense_alertas --max-items 5
    ./analytics/consulta.sh

Mudar o limite: `terraform -chdir=terraform apply -var bpm_max=110`
Encerrar: `./scripts/down.sh`

## Log imutavel para replay
O papel de log para reprocessamento e do object store (MinIO, JSON cru particionado por hora),
onde so adicionamos arquivos. Se o detector mudar, relemos os ultimos 6 meses dali.
O DynamoDB Streams guarda so 24 h, entao nao serve. Obs.: no lab nao ha Object Lock,
entao a imutabilidade e por convencao, e o volume e apagado no teardown.

## Diferencas em relacao ao enunciado
- LocalStack fixado em 4.12.0 (a tag latest passou a exigir token).
- MinIO pelo fork pgsty/silo (imagem minio/minio removida do Docker Hub).
- O Firehose local grava no S3 do LocalStack; a bridge fria copia para o MinIO particionado.

## Nota de autoria
Usamos o Claude (Anthropic) para gerar o esqueleto do docker-compose, scripts, Terraform,
Lambda, simulador, bridges, o rascunho do ADR e para revisar a Parte A.
Revisao manual do grupo: [PREENCHER o que cada um conferiu, testou e corrigiu].
