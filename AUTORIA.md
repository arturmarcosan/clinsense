Autoria e uso de IA
Ferramenta utilizada: Claude (Anthropic).

A maior parte do desenvolvimento, integração, execução, validação e revisão do projeto foi realizada por mim (Artur), contando também com a contribuição de Bruno em etapas do trabalho. O Claude foi utilizado como ferramenta de apoio em determinadas atividades, especialmente na geração de código e orientação durante a execução.

Uso e trechos

Trecho	Uso do Claude
docker-compose.yml, mosquitto/, minio/, scripts/	Auxílio na geração de código
terraform/main.tf, lambda/detector.py	Auxílio na geração de código
simulador/, bridge/, analytics/, requirements.txt	Auxílio na geração de código
.gitignore, .env.example	Auxílio na elaboração do conteúdo
README.md, docs/ADR-001-pipeline.md	Auxílio na elaboração do texto
Relatório (Partes A e B)	Elaborado integralmente por Artur, sem geração de respostas por IA
Execução	Orientações passo a passo e auxílio na correção de comandos
Screencast	Auxílio nos cortes, legendas e montagem
Execução e validação manual
Artur: Executei o pipeline no meu próprio computador e realizei pessoalmente a conferência dos seguintes itens:

Inicialização e funcionamento dos containers.
Execução do terraform apply.
Publicação e recebimento de mensagens MQTT.
Geração e armazenamento de arquivos no MinIO.
Consultas utilizando DuckDB.
Funcionamento dos alertas do P924.
Teste da alteração do limite de 120 para 110.
Execução do teardown e encerramento da infraestrutura.
Também fui responsável pela gravação do vídeo de demonstração, pela captura dos prints utilizados como evidências e pela elaboração integral do relatório (Partes A e B).

Bruno: Contribuiu para o desenvolvimento do projeto, participando de atividades realizadas em conjunto.