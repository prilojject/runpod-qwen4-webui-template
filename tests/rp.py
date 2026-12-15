#!/usr/bin/env python3
"""Tiny RunPod GraphQL helper. Usage: rp.py balance | deploy GPU_ID | pod ID | terminate ID"""
import json, os, sys, urllib.request
API = "https://api.runpod.io/graphql"
def gql(q, v=None):
    r = urllib.request.Request(API, json.dumps({"query": q, "variables": v or {}}).encode(),
        {"Authorization": "Bearer " + os.environ["RUNPOD_API_KEY"], "Content-Type": "application/json", "User-Agent": "rp-helper"})
    return json.load(urllib.request.urlopen(r, timeout=60))
cmd = sys.argv[1]
if cmd == "balance":
    print(json.dumps(gql("query{myself{clientBalance currentSpendPerHr pods{id name desiredStatus costPerHr} networkVolumes{id name}}}")["data"]["myself"]))
elif cmd == "deploy":
    gpu = sys.argv[2]; cloud = sys.argv[3] if len(sys.argv) > 3 else "COMMUNITY"
    inp = {"cloudType": cloud, "gpuCount": 1, "gpuTypeId": gpu, "name": "qwen4-webui-test",
           "imageName": os.environ.get("IMAGE", "ghcr.io/prilojject/runpod-qwen4-webui:latest"), "containerDiskInGb": 30,
           "volumeInGb": 60, "volumeMountPath": "/workspace", "ports": "8080/http,8000/http,22/tcp",
           "minVcpuCount": 2, "minMemoryInGb": 15,
           "env": [{"key": "CTX_SIZE", "value": "65536"}]}
    if os.environ.get("CUDA_VERS"): inp["allowedCudaVersions"] = os.environ["CUDA_VERS"].split(",")
    print(json.dumps(gql("mutation($i:PodFindAndDeployOnDemandInput){podFindAndDeployOnDemand(input:$i){id costPerHr machineId machine{gpuDisplayName location}}}", {"i": inp})))
elif cmd == "pod":
    print(json.dumps(gql("query($i:PodFilter){pod(input:$i){id desiredStatus costPerHr lastStatusChange uptimeSeconds runtime{uptimeInSeconds ports{ip isIpPublic privatePort publicPort type} gpus{gpuUtilPercent memoryUtilPercent}}}}", {"i": {"podId": sys.argv[2]}})))
elif cmd == "terminate":
    print(json.dumps(gql("mutation($i:PodTerminateInput!){podTerminate(input:$i)}", {"i": {"podId": sys.argv[2]}})))
