"""10 pulseiras ClinSense (Maua). Dados sinteticos."""
import json
import os
import random
import time
from datetime import datetime, timezone

import paho.mqtt.client as mqtt

ANOMALO = "P924"
PACIENTES = [f"P{n:03d}" for n in range(1, 10)] + [ANOMALO]


def leitura(paciente, t):
    bpm = round(random.gauss(75, 8))
    spo2 = min(100, max(90, round(random.gauss(97, 2))))
    if paciente == ANOMALO and 120 <= t < 300:  # apos 120 s, por 3 min
        bpm = random.randint(125, 150)
        spo2 = random.randint(85, 91)
    ts = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    return {"patient_id": paciente, "ts": ts, "bpm": bpm, "spo2": spo2}


def main():
    cli = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2)
    # um unico usuario/senha compartilhado pelas 10 pulseiras
    cli.username_pw_set(os.environ["MQTT_USER"], os.environ["MQTT_PASSWORD"])
    cli.connect("127.0.0.1", 1883)
    cli.loop_start()
    inicio = time.monotonic()
    while True:
        t = time.monotonic() - inicio
        for paciente in PACIENTES:
            dado = leitura(paciente, t)
            topico = f"clinsense/pacientes/{paciente}/telemetria"
            # QoS 1: o cliente enfileira e reenvia se a conexao cair
            cli.publish(topico, json.dumps(dado), qos=1, retain=True)
            if paciente == ANOMALO:
                print(f"t={t:5.0f}s {dado}")
        time.sleep(5)


if __name__ == "__main__":
    main()
