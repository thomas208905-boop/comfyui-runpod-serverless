import os
import json
import time
import uuid
import base64
import subprocess
import requests
import runpod

COMFY_HOST = "127.0.0.1"
COMFY_PORT = 8188
COMFY_URL = f"http://{COMFY_HOST}:{COMFY_PORT}"


def wait_for_comfyui(timeout=180):
    start = time.time()
    while time.time() - start < timeout:
        try:
            r = requests.get(f"{COMFY_URL}/system_stats", timeout=3)
            if r.status_code == 200:
                print("ComfyUI is ready")
                return True
        except Exception:
            pass

        print("Waiting for ComfyUI...")
        time.sleep(2)

    raise RuntimeError("ComfyUI did not start in time")


def queue_prompt(workflow):
    payload = {"prompt": workflow}
    r = requests.post(f"{COMFY_URL}/prompt", json=payload, timeout=30)
    r.raise_for_status()
    return r.json()["prompt_id"]


def wait_for_result(prompt_id, timeout=900):
    start = time.time()

    while time.time() - start < timeout:
        r = requests.get(f"{COMFY_URL}/history/{prompt_id}", timeout=30)
        r.raise_for_status()
        history = r.json()

        if prompt_id in history:
            return history[prompt_id]

        time.sleep(1)

    raise RuntimeError("Generation timeout")


def image_to_base64(filename, subfolder="", folder_type="output"):
    params = {
        "filename": filename,
        "subfolder": subfolder,
        "type": folder_type
    }

    r = requests.get(f"{COMFY_URL}/view", params=params, timeout=60)
    r.raise_for_status()

    return base64.b64encode(r.content).decode("utf-8")


def handler(job):
    """
    Input example:
    {
      "workflow": {...},
      "timeout": 900
    }
    """

    job_input = job.get("input", {})
    workflow = job_input.get("workflow")
    timeout = job_input.get("timeout", 900)

    if workflow is None:
        return {
            "error": "Missing input.workflow"
        }

    try:
        prompt_id = queue_prompt(workflow)
        result = wait_for_result(prompt_id, timeout=timeout)

        images = []

        outputs = result.get("outputs", {})
        for node_id, node_output in outputs.items():
            if "images" in node_output:
                for img in node_output["images"]:
                    images.append({
                        "filename": img.get("filename"),
                        "subfolder": img.get("subfolder", ""),
                        "type": img.get("type", "output"),
                        "base64": image_to_base64(
                            img.get("filename"),
                            img.get("subfolder", ""),
                            img.get("type", "output")
                        )
                    })

        return {
            "prompt_id": prompt_id,
            "images": images,
            "raw": result
        }

    except Exception as e:
        return {
            "error": str(e)
        }


if __name__ == "__main__":
    wait_for_comfyui()
    runpod.serverless.start({"handler": handler})