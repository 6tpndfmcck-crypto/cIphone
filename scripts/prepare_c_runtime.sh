#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
revision=648c4a89997a351eef75cdaec3ef5b89d4937dec
cache="${CIPHONE_TOOLCHAIN_CACHE:-.c-toolchain}"
mkdir -p "$cache" c-runtime
for asset in clang lld memfs sysroot.tar shared.js LICENSE LICENSE.llvm; do
    if [ ! -s "$cache/$asset" ]; then
        curl -fsSL --retry 3 "https://raw.githubusercontent.com/binji/wasm-clang/$revision/$asset" -o "$cache/$asset.partial"
        mv "$cache/$asset.partial" "$cache/$asset"
    fi
done
(
    cd "$cache"
    shasum -a 256 -c <<'CHECKSUMS'
2a466f0e990329d3230b869d04fc20803eae96a7feb3a3f6c93e25a77b8aed1d  clang
36419ed202011765222098d7701218378b67f634d50f0a4625059ae2c9860f48  lld
2c72ee42bd9430029dda8c6bafc9f37143f6fe88d5f1ea950a70259ab748bcfe  memfs
2435a7b549af30c2be7ec249c405bc2e911ab0c6003012f0909ec3c131bff867  sysroot.tar
4de0be862bda1a7571c1f0632abe3c62c47a56e734cc6b703155805a4b160b1c  shared.js
cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30  LICENSE
ebcd9bbf783a73d05c53ba4d586b8d5813dcdf3bbec50265860ccc885e606f47  LICENSE.llvm
CHECKSUMS
)
node scripts/prepare_iostream_pch.mjs "$cache"
python3 - "$cache" <<'PY'
import base64
import json
from pathlib import Path
import shutil
import sys

source = Path(sys.argv[1])
runtime = Path("c-runtime")
with (runtime / "toolchain.js").open("w", encoding="utf-8") as out:
    out.write("const toolchain = {\n")
    for name in ("clang", "lld", "memfs", "sysroot.tar", "iostream.pch"):
        encoded = base64.b64encode((source / name).read_bytes()).decode("ascii")
        out.write(f"  {json.dumps(name)}: {json.dumps(encoded)},\n")
    out.write("  \"ciphone_graphics.h\": " + json.dumps(base64.b64encode((runtime / "ciphone_graphics.h").read_bytes()).decode("ascii")) + ",\n")
    out.write("};\n")
with (runtime / "worker-source.js").open("w", encoding="utf-8") as out:
    upstream = (source / "shared.js").read_text()
    clock_stub = "throw new NotImplemented('wasi_unstable', 'clock_time_get');"
    if upstream.count(clock_stub) != 1:
        raise SystemExit("The wasm-clang clock stub changed. Check the WASI adapter.")
    upstream = upstream.replace(clock_stub, "return wasiClockTimeGet(this.mem, clock_id, time_out);")
    worker = "\n".join([upstream] + [(runtime / name).read_text() for name in (
        "wasi-clock.js", "graphics-worker.js", "worker.js"
    )])
    out.write("const workerSource = " + json.dumps(worker) + ";\n")
for name in ("LICENSE", "LICENSE.llvm"):
    shutil.copyfile(source / name, runtime / ("wasm-clang-" + name))
PY
