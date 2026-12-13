"""Paints FriendGlow art with ComfyUI on the worker PC (Qwen Image Edit 2511 + Lightning 4-step
LoRA), with Stjartgruppen's marker wheel ring as the style reference, so FriendGlow looks like it
comes from the same workshop. See art/STYLE.md.

Usage: python -I comfy.py <out.png> <prompt name> [--seed N]
The prompts are in PROMPTS below. Output goes to art/source/ (not in git); make_icon.py turns
the icon painting into FriendGlow/Media/icon.tga.
"""
import json
import random
import subprocess
import sys
import time
import urllib.parse
import urllib.request
import uuid
from pathlib import Path

HERE = Path(__file__).resolve().parent
STYLE_REF = HERE.parents[1] / "Stjartgruppen" / "art-bible" / "source" / "wheel-ring.png"

STYLE = (
    "Using the art style of the ornate ring in image 1 (painterly high-fantasy game UI art, embossed "
    "polished gold with bright highlights and warm shadows on dark weathered iron, spiky notched "
    "battle-worn edges, small gold rivets, warm rim light from the upper left), "
)

# name: (prompt, width, height). Prompts that mention image 1 get the style reference; a full
# scene doesn't, because the model then paints the ring into the scene.
PROMPTS = {
    "icon": (STYLE + "paint a single round game icon medallion: a thick embossed gold rim with short spiky "
             "points, a dark iron disc inside it, and in the middle two small hooded adventurer silhouettes "
             "standing side by side, each wrapped in a soft bright glow, one green and one pink. Bold, simple, "
             "easy to read when very small. Seen straight from the front, centered, filling most of the frame, "
             "on a plain flat black background, nothing else in the image. No text, no letters, no logos.",
             1024, 1024),
    "preview": ("Painterly high-fantasy game illustration like a warm golden-hour oil painting, soft rim light, "
                "rich greens and warm golds: a busy battlefield in a green valley with a stone fortress, many "
                "armored adventurers fighting in a big crowd. Two of the adventurers in the crowd stand out "
                "because each is surrounded by a soft glowing outline, one bright green and one bright pink, so "
                "your eye finds them at once. Seen from behind and above, like a game camera. No text, no "
                "letters, no logos, no user interface.",
                1344, 768),
}

def host():
    out = subprocess.run(["ssh", "-G", "henrik-stationary"], capture_output=True, text=True).stdout
    for line in out.splitlines():
        if line.startswith("hostname "):
            return "http://" + line.split()[1] + ":8188"
    raise SystemExit("no host for henrik-stationary in ~/.ssh/config")


def upload(base, path):
    boundary = uuid.uuid4().hex
    body = (
        f"--{boundary}\r\nContent-Disposition: form-data; name=\"image\"; filename=\"{path.name}\"\r\n"
        "Content-Type: image/png\r\n\r\n"
    ).encode() + path.read_bytes() + (
        f"\r\n--{boundary}\r\nContent-Disposition: form-data; name=\"overwrite\"\r\n\r\ntrue"
        f"\r\n--{boundary}--\r\n"
    ).encode()
    req = urllib.request.Request(base + "/upload/image", body,
                                 {"Content-Type": f"multipart/form-data; boundary={boundary}"})
    return json.load(urllib.request.urlopen(req))["name"]


def workflow(ref_name, prompt, seed, prefix, width, height):
    return {
        "1": {"class_type": "UNETLoader", "inputs": {"unet_name": "qwen_image_edit_2511_int8_convrot.safetensors", "weight_dtype": "default"}},
        "2": {"class_type": "LoraLoaderModelOnly", "inputs": {"model": ["1", 0], "lora_name": "Qwen-Image-Edit-2511-Lightning-4steps-V1.0-bf16.safetensors", "strength_model": 1.0}},
        "3": {"class_type": "ModelSamplingAuraFlow", "inputs": {"model": ["2", 0], "shift": 3.0}},
        "4": {"class_type": "CFGNorm", "inputs": {"model": ["3", 0], "strength": 1.0}},
        "5": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_2.5_vl_7b_fp8_scaled.safetensors", "type": "qwen_image"}},
        "6": {"class_type": "VAELoader", "inputs": {"vae_name": "qwen_image_vae.safetensors"}},
        "7": {"class_type": "LoadImage", "inputs": {"image": ref_name}},
        "8": {"class_type": "TextEncodeQwenImageEditPlus", "inputs": {"clip": ["5", 0], "prompt": prompt, "vae": ["6", 0], "image1": ["7", 0]}},
        "9": {"class_type": "TextEncodeQwenImageEditPlus", "inputs": {"clip": ["5", 0], "prompt": "", "vae": ["6", 0], "image1": ["7", 0]}},
        "10": {"class_type": "EmptySD3LatentImage", "inputs": {"width": width, "height": height, "batch_size": 1}},
        "11": {"class_type": "KSampler", "inputs": {"model": ["4", 0], "seed": seed, "steps": 4, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "positive": ["8", 0], "negative": ["9", 0], "latent_image": ["10", 0], "denoise": 1.0}},
        "12": {"class_type": "VAEDecode", "inputs": {"samples": ["11", 0], "vae": ["6", 0]}},
        "13": {"class_type": "SaveImage", "inputs": {"images": ["12", 0], "filename_prefix": prefix}},
    }


def run(base, graph, dest):
    req = urllib.request.Request(base + "/prompt", json.dumps({"prompt": graph}).encode(),
                                 {"Content-Type": "application/json"})
    pid = json.load(urllib.request.urlopen(req))["prompt_id"]
    for _ in range(600):
        time.sleep(2)
        hist = json.load(urllib.request.urlopen(f"{base}/history/{pid}"))
        if pid in hist:
            entry = hist[pid]
            if entry.get("status", {}).get("status_str") == "error":
                raise SystemExit(json.dumps(entry["status"], indent=1)[:2000])
            img = entry["outputs"]["13"]["images"][0]
            q = urllib.parse.urlencode(img)
            dest.write_bytes(urllib.request.urlopen(f"{base}/view?{q}").read())
            return
    raise SystemExit("timed out")


def main():
    args = sys.argv[1:]
    seed = random.randint(1, 2**31)
    if "--seed" in args:
        i = args.index("--seed")
        seed = int(args[i + 1])
        del args[i:i + 2]
    out, name = Path(args[0]), args[1]
    prompt, width, height = PROMPTS[name]
    out.parent.mkdir(parents=True, exist_ok=True)
    base = host()
    ref = upload(base, STYLE_REF)
    t = time.time()
    graph = workflow(ref, prompt, seed, "friendglow/" + name, width, height)
    if "image 1" not in prompt:  # no style reference: plain text-to-image
        del graph["7"]
        del graph["8"]["inputs"]["image1"]
        del graph["9"]["inputs"]["image1"]
    run(base, graph, out)
    print(f"{out.name}  seed {seed}  {time.time() - t:.0f} s", flush=True)


if __name__ == "__main__":
    main()
