"""Print one install command of a kit descriptor: hook-command.py FILE INDEX."""

import sys

import yaml

with open(sys.argv[1], encoding="utf-8") as descriptor:
    kit = yaml.safe_load(descriptor)
[lifecycle] = [
    capability
    for capability in kit["capabilities"]
    if capability["type"].startswith("com.docker.sandbox/lifecycle@")
]
sys.stdout.write(lifecycle["config"]["install"][int(sys.argv[2])]["command"])
