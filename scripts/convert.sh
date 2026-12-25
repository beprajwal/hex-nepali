#!/usr/bin/env bash
# Download a Nepali-English speech model and convert it to a Q8_0 GGUF for Hex.
#
#   ./scripts/convert.sh [turbo|sravaani] [work folder]
#
# Needs git, uv, and a C++ compiler (Xcode Command Line Tools), and about 8 GB free.
# Without arguments it converts turbo in ./work.
set -euo pipefail

model=${1:-turbo}
case $model in
  turbo)
    repo=ailabpvtltd/whisper-large-v3-turbo-nepali-english-codemix-asr
    revision=8eff5c489628694a9f3ff2a02f3225ccfd6c6046
    files=()
    output=nepali-english-whisper-turbo-Q8_0.gguf
    ;;
  sravaani)
    repo=ailabpvtltd/sravaani-nepali-english-codemix-asr
    revision=f7c6ed1f9fab30da9060b0d4731a7539317ea724
    files=(sravaani-ne-en-codemix-12ep.nemo)
    output=nepali-english-sravaani-Q8_0.gguf
    ;;
  *)
    echo "Unknown model: $model. Choose turbo or sravaani." >&2
    exit 2
    ;;
esac
tcpp_rev=e5570b1e4584eacfb075d245366dc22a940e0f6e # the revision Hex 3.9.1's source pins

here=$(cd "$(dirname "$0")" && pwd)
work=${2:-$here/../work}
mkdir -p "$work"
cd "$work"

[ -d venv ] || uv venv -q --python 3.12 venv
uv pip install -q --python venv/bin/python -r "$here/requirements.txt"

# ${files[@]+...} keeps an empty list from failing on macOS's bash 3.2.
venv/bin/hf download "$repo" ${files[@]+"${files[@]}"} --revision "$revision" --local-dir "$model"

[ -d transcribe.cpp ] || git clone -q https://github.com/anomalyco/transcribe.cpp
git -C transcribe.cpp checkout -q --force "$tcpp_rev"
git -C transcribe.cpp submodule update -q --init --depth 1
(
  cd transcribe.cpp
  uvx -q cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DTRANSCRIBE_BUILD_TOOLS=ON
  uvx -q cmake --build build -j 8 --target transcribe-quantize
) > build.log 2>&1 || { tail -20 build.log >&2; exit 1; }

if [ "$model" = turbo ]; then
  # The converter labels every large-v3-turbo as MIT. This fine-tune is CC BY-NC 4.0.
  converter=transcribe.cpp/scripts/convert-whisper.py
  sed -i.bak 's|"whisper-large-v3-turbo": ("mit", "MIT License", "https://opensource.org/license/mit")|"whisper-large-v3-turbo": ("cc-by-nc-4.0", "CC BY-NC 4.0", "https://creativecommons.org/licenses/by-nc/4.0/")|' "$converter"
  grep -q '"whisper-large-v3-turbo": ("cc-by-nc-4.0"' "$converter"

  mkdir -p f32
  cp turbo/*.json turbo/merges.txt f32/
  venv/bin/python "$here/widen.py" turbo/model.safetensors f32/model.safetensors
  venv/bin/python "$converter" f32 f32.gguf --variant whisper-large-v3-turbo --repo-id "$repo"
  rm -r f32
else
  venv/bin/python "$here/convert_sravaani.py" transcribe.cpp "sravaani/${files[0]}" f32.gguf
fi

transcribe.cpp/build/bin/transcribe-quantize f32.gguf "$output" --quant Q8_0
rm f32.gguf

echo "Done: $PWD/$output"
