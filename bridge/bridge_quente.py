"""Pipeline quente: MQTT -> Lambda detector (faz o papel da IoT Rule)."""
import json

from comum import assinar, aws

lam = aws("lambda")


def invocar(dado):
    lam.invoke(FunctionName="clinsense_detector", InvocationType="Event",
               Payload=json.dumps(dado).encode())


if __name__ == "__main__":
    assinar(invocar)
