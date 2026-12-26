"""Offline checks for the CRD, sample and generation reproducibility (PyYAML)."""
import json
from pathlib import Path
import subprocess

import yaml

crd = Path("config/crd/atlas.io_gpunodetopologies.yaml")
types = Path("api/v1alpha1/types_generated.go")
before = (crd.read_bytes(), types.read_bytes())
subprocess.run(["python3", "hack/generate.py"], check=True)
if before != (crd.read_bytes(), types.read_bytes()):
    raise SystemExit("Generated files changed. Review the diff and rerun.")
spec = yaml.safe_load(crd.read_text())["spec"]
sample = yaml.safe_load(Path("config/samples/gpunodetopology.yaml").read_text())
version, = spec["versions"]
schema = version["schema"]["openAPIV3Schema"]
assert schema == json.loads(Path("api/v1alpha1/topology.json").read_text())
assert spec["scope"] == "Cluster" and version["subresources"] == {"status": {}}
assert sample["apiVersion"] == spec["group"] + "/" + version["name"]
assert sample["kind"] == spec["names"]["kind"]
assert sample["metadata"]["name"] == sample["spec"]["nodeName"]
assert "status" not in sample
status = schema["properties"]["status"]["properties"]
for field, key in [("gpuModels", "model"), ("numa", "id"), ("conditions", "type")]:
    prop = status[field]
    assert prop["x-kubernetes-list-type"] == "map"
    assert prop["x-kubernetes-list-map-keys"] == [key]
    assert key in prop["items"]["required"]
assert status["gpuModels"]["items"]["properties"]["count"]["minimum"] == 1
print("Topology contract and generated files verified.")
