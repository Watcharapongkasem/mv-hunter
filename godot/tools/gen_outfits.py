"""Send the prompts in outfit_prompts.json to Gemini and save the pictures in art/raw_outfit/.

  python gen_outfits.py --only a0_0     one picture, to check the style first
  python gen_outfits.py                 every outfit that has no picture yet
  python gen_outfits.py --ref x.png     also send a picture to copy the style from

Needs GEMINI_API_KEY. GEMINI_IMAGE_MODEL overrides the model id.
"""
import argparse
import base64
import json
import mimetypes
import os
import pathlib
import sys
import urllib.error
import urllib.request

HERE = pathlib.Path(__file__).resolve().parent
OUT = HERE.parent / "art" / "raw_outfit"
MODEL = os.environ.get("GEMINI_IMAGE_MODEL", "gemini-3.1-flash-image")


def generate(key, parts):
    body = {"contents": [{"parts": parts}],
            "generationConfig": {"responseModalities": ["TEXT", "IMAGE"]}}
    req = urllib.request.Request(
        f"https://generativelanguage.googleapis.com/v1beta/models/{MODEL}:generateContent",
        data=json.dumps(body).encode(),
        headers={"Content-Type": "application/json", "x-goog-api-key": key})
    with urllib.request.urlopen(req, timeout=180) as res:
        reply = json.load(res)
    for cand in reply.get("candidates", []):
        for part in cand.get("content", {}).get("parts", []):
            if "inlineData" in part:
                return part["inlineData"]
    raise RuntimeError("no picture in the reply: " + json.dumps(reply)[:500])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", help="one outfit id, e.g. a0_0")
    ap.add_argument("--ref", help="style reference picture")
    args = ap.parse_args()

    key = os.environ.get("GEMINI_API_KEY")
    if not key:
        sys.exit("GEMINI_API_KEY is not set")

    data = json.loads((HERE / "outfit_prompts.json").read_text(encoding="utf-8"))
    todo = [o for o in data["outfits"] if args.only in (None, o["id"])]
    if not todo:
        sys.exit(f"no outfit with id {args.only}")

    ref = []
    if args.ref:
        path = pathlib.Path(args.ref)
        ref = [{"inlineData": {"mimeType": mimetypes.guess_type(path.name)[0] or "image/png",
                               "data": base64.b64encode(path.read_bytes()).decode()}},
               {"text": "Copy only the art style of this picture, not its subject."}]

    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / ".gdignore").touch()  # keep the big raw pictures out of the Godot export

    for o in todo:
        if not args.only and list(OUT.glob(o["id"] + ".*")):
            print(o["id"], "already there, skipped")
            continue
        # magenta behind green costumes, so the background can still be cut out
        green = "green" in o["prompt"].lower()
        bg = "magenta (#FF00FF)" if green else "green (#00FF00)"
        text = data["style"].replace("{bg}", bg) + "\nCostume: " + o["prompt"]
        try:
            pic = generate(key, ref + [{"text": text}])
        except urllib.error.HTTPError as e:
            sys.exit(f"{o['id']}: HTTP {e.code} (model {MODEL})\n{e.read().decode(errors='replace')[:800]}")
        ext = {"image/jpeg": "jpg", "image/webp": "webp"}.get(pic.get("mimeType"), "png")
        path = OUT / f"{o['id']}.{ext}"
        path.write_bytes(base64.b64decode(pic["data"]))
        print(o["id"], o["name"], "->", path)


if __name__ == "__main__":
    main()
