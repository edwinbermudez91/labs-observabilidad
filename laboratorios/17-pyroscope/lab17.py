import time
import pyroscope

pyroscope.configure(application_name="lab17.cpu", server_address="http://127.0.0.1:14040")

def calcular():
    return sum(i * i for i in range(300_000))

fin = time.monotonic() + 60
while time.monotonic() < fin:
    calcular()
