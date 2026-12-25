#!/usr/bin/env bash
# Download the Nepali-English Whisper model and convert it to a Q8_0 GGUF for Hex.
# Needs git, uv, and a C++ compiler (Xcode Command Line Tools), and about 8 GB free.
# Everything goes in ./work, or in the folder given as the first argument.
set -euo pipefail

repo=ailabpvtltd/whisper-large-v3-turbo-nepali-english-codemix-asr
model_rev=8eff5c489628694a9f3ff2a02f3225ccfd6c6046
tcpp_rev=e5570b1e4584eacfb075d245366dc22a940e0f6e # the revision Hex 3.9.1's source pins

here=$(cd "$(dirname "$0")" && pwd)
work=${1:-$here/../work}
mkdir -p "$work"
cd "$work"

[ -d venv ] || uv venv -q --python 3.12 venv
uv pip install -q --python venv/bin/python -r "$here/requirements.txt"

venv/bin/hf download "$repo" --revision "$model_rev" --local-dir model

[ -d transcribe.cpp ] || git clone -q https://github.com/anomalyco/transcribe.cpp
git -C transcribe.cpp checkout -q --force "$tcpp_rev"
git -C transcribe.cpp submodule update -q --init --depth 1
(
  cd transcribe.cpp
  uvx -q cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DTRANSCRIBE_BUILD_TOOLS=ON
  uvx -q cmake --build build -j 8 --target transcribe-quantize
) > build.log 2>&1 || { tail -20 build.log >&2; exit 1; }

# The converter labels every large-v3-turbo as MIT. This fine-tune is CC BY-NC 4.0.
converter=transcribe.cpp/scripts/convert-whisper.py
sed -i.bak 's|"whisper-large-v3-turbo": ("mit", "MIT License", "https://opensource.org/license/mit")|"whisper-large-v3-turbo": ("cc-by-nc-4.0", "CC BY-NC 4.0", "https://creativecommons.org/licenses/by-nc/4.0/")|' "$converter"
grep -q '"whisper-large-v3-turbo": ("cc-by-nc-4.0"' "$converter"

mkdir -p f32
cp model/*.json model/merges.txt f32/
venv/bin/python "$here/widen.py" model/model.safetensors f32/model.safetensors
venv/bin/python "$converter" f32 nepali-f32.gguf --variant whisper-large-v3-turbo --repo-id "$repo"
transcribe.cpp/build/bin/transcribe-quantize nepali-f32.gguf nepali-english-whisper-turbo-Q8_0.gguf --quant Q8_0
rm -r f32 nepali-f32.gguf

echo "Done: $PWD/nepali-english-whisper-turbo-Q8_0.gguf"
