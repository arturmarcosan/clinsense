import json
import os

import boto3
import paho.mqtt.client as mqtt


def aws(servico):
    return boto3.client(servico, endpoint_url="http://127.0.0.1:4566", region_name="us-east-1",
                        aws_access_key_id="test", aws_secret_access_key="test")


def assinar(callback):
    """Assina a telemetria e chama callback(dict) para cada mensagem nova."""
    def conectado(cli, userdata, flags, rc, props):
        cli.subscribe("clinsense/pacientes/+/telemetria", qos=1)

    def mensagem(cli, userdata, msg):
        if msg.retain:  # copia antiga retida no broker
            return
        try:
            callback(json.loads(msg.payload))
        except Exception as erro:
            print("falha:", erro)

    cli = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2)
    cli.username_pw_set(os.environ["MQTT_USER"], os.environ["MQTT_PASSWORD"])
    cli.on_connect = conectado
    cli.on_message = mensagem
    cli.connect("127.0.0.1", 1883)
    cli.loop_forever()
