import json
import os
import time

import boto3

dynamodb = boto3.resource("dynamodb")
sns = boto3.client("sns")

BPM_MAX = int(os.environ.get("BPM_MAX", "120"))
BPM_MIN = int(os.environ.get("BPM_MIN", "50"))
SPO2_MIN = int(os.environ.get("SPO2_MIN", "92"))


def handler(event, context):
    agora = int(time.time())
    leitura = {k: event[k] for k in ("patient_id", "ts", "bpm", "spo2")}

    # camada quente: toda leitura, TTL de 24 h
    dynamodb.Table("clinsense_quente").put_item(
        Item={**leitura, "expira_em": agora + 24 * 3600})

    anomalo = (leitura["bpm"] > BPM_MAX or leitura["bpm"] < BPM_MIN
               or leitura["spo2"] < SPO2_MIN)
    if anomalo:
        msg = (f"ALERTA patient_id={leitura['patient_id']} bpm={leitura['bpm']} "
               f"spo2={leitura['spo2']} limite_bpm={BPM_MAX} ts={leitura['ts']}")
        print(msg)
        sns.publish(TopicArn=os.environ["TOPIC_ARN"],
                    Subject="Alerta ClinSense", Message=msg)
        dynamodb.Table("clinsense_alertas").put_item(
            Item={**leitura, "expira_em": agora + 30 * 24 * 3600})
    return {"alerta": anomalo}
