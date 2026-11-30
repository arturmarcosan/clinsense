"""Pipeline fria: MQTT -> Firehose -> (copia particionada) -> MinIO."""
import hashlib
import json
import os
import threading
import time

import boto3

from comum import assinar, aws

firehose = aws("firehose")
s3_buffer = aws("s3")
minio = boto3.client("s3", endpoint_url="http://127.0.0.1:9000", region_name="us-east-1",
                     aws_access_key_id=os.environ["MINIO_APP_USER"],
                     aws_secret_access_key=os.environ["MINIO_APP_PASSWORD"])


def particionar(conteudo):
    """Agrupa linhas JSON pela hora do campo ts."""
    grupos = {}
    for linha in conteudo.splitlines():
        if linha.strip():
            ts = json.loads(linha)["ts"]  # 2026-11-30T21:05:00Z
            prefixo = f"year={ts[0:4]}/month={ts[5:7]}/day={ts[8:10]}/hour={ts[11:13]}"
            grupos.setdefault(prefixo, []).append(linha)
    return grupos


def espelhar():
    # O Firehose do LocalStack so grava no S3 interno; copiamos para o MinIO
    feitos = set()
    while True:
        try:
            paginas = s3_buffer.get_paginator("list_objects_v2").paginate(Bucket="clinsense-firehose")
            for pagina in paginas:
                for obj in pagina.get("Contents", []):
                    chave = obj["Key"]
                    if chave in feitos:
                        continue
                    corpo = s3_buffer.get_object(Bucket="clinsense-firehose", Key=chave)["Body"].read().decode()
                    nome = hashlib.sha1(chave.encode()).hexdigest()
                    for prefixo, linhas in particionar(corpo).items():
                        minio.put_object(Bucket="clinsense-raw", Key=f"{prefixo}/{nome}.json",
                                         Body=("\n".join(linhas) + "\n").encode())
                    feitos.add(chave)
                    print("copiado para o MinIO:", chave)
        except Exception as erro:
            print("espelho:", erro)
        time.sleep(15)


def enviar(dado):
    firehose.put_record(DeliveryStreamName="clinsense-telemetria",
                        Record={"Data": (json.dumps(dado) + "\n").encode()})


if __name__ == "__main__":
    threading.Thread(target=espelhar, daemon=True).start()
    assinar(enviar)
