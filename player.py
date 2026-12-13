"""Bundle the three final cartridges and emulator into an offline HTML file."""
import base64
import json
import os
from pathlib import Path
import subprocess

modules = Path("build/web/node_modules").resolve()
bundle = subprocess.check_output(
    [modules/".bin/esbuild", "player.js", "--bundle", "--minify", "--platform=browser"],
    env={**os.environ, "NODE_PATH": str(modules)}, text=True)
assets = {}


def encoded(path):
    return base64.b64encode(Path(path).read_bytes()).decode()


for tv in ("SECAM", "PAL", "NTSC"):
    assets[tv] = encoded(f"build/Le-Terrier-{tv}.bin")
licenses = "\n".join(p.read_text(errors="replace") for p in modules.glob("*/LICENSE*") if p.is_file())
page = Path("player.html").read_text().replace("LICENSES", licenses.replace("--", "—"))
page = page.replace("/*DATA*/", json.dumps(assets)).replace("/*BUNDLE*/", bundle.replace("</script","<\\/script"))
Path("Le-Terrier.html").write_text(page)
