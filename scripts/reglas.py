"""Valida y prueba las reglas directamente desde los CR de Prometheus."""
import subprocess
import tempfile
from pathlib import Path

import yaml

root = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as temp:
    for lab, name in [("06", "red"), ("10", "slo")]:
        path, = root.glob(f"manifiestos/lab-{lab}*/*rule*.yaml")
        spec = yaml.safe_load(path.read_text())["spec"]
        target = Path(temp, name + ".yaml")
        target.write_text(yaml.safe_dump(spec))
        subprocess.run(["promtool", "check", "rules", target], check=True)
    suite = Path(temp, "promql.yaml")
    suite.write_bytes((root / "tests/promql.yaml").read_bytes())
    subprocess.run(["promtool", "test", "rules", suite.name], cwd=temp, check=True)
