# ADR-001: Pipeline ClinSense

## Contexto
40 pulseiras (10 no lab), leitura a cada 5 s, alerta em menos de 30 s, consulta historica
sem travar a ingestao e reprocessamento. Grupo estudante, sem orcamento.

## Decisao
Caminho B (LocalStack + Docker Compose), com duas pipelines paralelas a partir do MQTT:
buffer (Firehose) com JSON cru no object store, e Lambda com DynamoDB e SNS.
Nao usamos Kafka nem Parquet.

- Custo e risco: tudo local, custo zero e sem risco de cobranca em cartao.
- Free Tier: Kinesis Data Streams e Timestream nao entram no Free Tier considerado.
- Volume: 8 mensagens/s com 40 pacientes nao justifica operar um cluster Kafka.
- Lock-in: o Google descontinuou o Cloud IoT Core em 2023. MQTT e JSON sao portaveis;
  Firehose, Lambda e DynamoDB continuam sendo dependencia da AWS.

## Consequencias
Positivas: simples, barato, reproduzivel e com historico legivel para replay.
Negativas: JSON ocupa mais e e mais lento de consultar que Parquet; o buffer nao tem replay
(usamos o object store); LocalStack nao reproduz limites, IAM nem disponibilidade reais e
nao envia e-mail de verdade (a evidencia e o log da Lambda); precisamos de uma bridge no
lugar da IoT Rule e de uma copia do S3 local para o MinIO.

Atende porque o objetivo do lab e demonstrar o fluxo ingestao, detector e alerta, e a
mesma separacao quente/frio pode ser levada para a AWS.
