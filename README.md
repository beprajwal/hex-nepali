# hex-nepali

Dictate Nepali mixed with English in [Hex](https://github.com/anomalyco/hex), on your own
computer, and get Romanized Nepali:

| | |
|---|---|
| The model writes | मैले हिजो meeting मा भनेको थिएँ यो काम आज सक्नुपर्छ |
| Hex pastes | maile hijo meeting ma bhaneko thiye yo kaam aaja saknuparcha |

There are two parts:

- `scripts/convert.sh` converts AI Lab's
  [Nepali-English Whisper model](https://huggingface.co/ailabpvtltd/whisper-large-v3-turbo-nepali-english-codemix-asr)
  to a GGUF file that Hex can import.
- `hex/romanize.ts` is a Hex transform that turns Devanagari into casual Roman spelling and
  leaves English alone. Skip it if you want Devanagari.

Tested with Hex 3.9.1 on an Apple Silicon Mac.

## Set up

### 1. Convert the model

You need [uv](https://docs.astral.sh/uv/), git, the Xcode Command Line Tools, and about 8 GB of
free space.

```sh
./scripts/convert.sh
```

The result is an 886 MB file in `work/`. You can delete `work/` after the next step, because Hex
keeps its own copy.

### 2. Import it into Hex

```sh
hex model import work/nepali-english-whisper-turbo-Q8_0.gguf --name "Nepali-English Whisper turbo"
hex model use custom-<id> --language ne   # the id that import printed
```

### 3. Add the romanizer

If you don't have a `~/.config/hex/hex.config.ts` yet:

```sh
hex commands init
cp hex/romanize.ts hex/hex.config.ts ~/.config/hex/
hex commands check
```

If you already have transforms, copy only `romanize.ts` and add the `romanize-nepali` entry from
`hex/hex.config.ts` to your config.

Then select **Romanize Nepali** in Hex's Output pane.

### 4. Optional: a shortcut to swap with English

This makes Option+Shift+N swap between Nepali and Parakeet English. Parakeet must already be
downloaded.

```sh
hex labs on model-switch-shortcut
hex settings set model_switch_other '{"model":"parakeet_unified_en","language":"en"}'
hex settings set model_switch_hotkey option+shift+n
```

## Change a spelling

Romanized Nepali has no single standard. Add any word you spell differently to `EXCEPTIONS` in
`romanize.ts`; Hex reloads it when you save. Suffixes such as `को` and `लाई` still attach to it.

Run the tests with `npm test` (Node 22.18 or later).

## Limits

- The model writes lowercase English, no punctuation, and numbers as words.
- Hex can't show live words while you speak with a Whisper model. Text appears when you stop.
- The romanizer uses rules and a short exception list, so some words will look odd.

## Credit

The speech recognition is the work of Jeevan Neupane, Janardan Bhetwal, Kshitiz Paudel, Anup Aryal,
and Bipin Bashyal at [AI Lab Pvt. Ltd.](https://ailab.com.np/), Nepal. They collected the data and
trained the
[model](https://huggingface.co/ailabpvtltd/whisper-large-v3-turbo-nepali-english-codemix-asr). This
repository only converts it for Hex and romanizes its output. If you use the model, cite them:

```bibtex
@misc{neupane2026codemix,
  title  = {Nepali--English Code-Mixed Speech Recognition: From Data Collection to Fine-Tuning Speech Foundation Models},
  author = {Neupane, Jeevan and Bhetwal, Janardan and Paudel, Kshitiz and Aryal, Anup and Bashyal, Bipin},
  year   = {2026},
  note   = {AI Lab Pvt. Ltd., manuscript in preparation}
}
```

Their training data includes [OpenSLR 54](https://openslr.org/54/) (CC BY-SA 4.0) and
[saileshbro/nepali-cs-asr](https://huggingface.co/datasets/saileshbro/nepali-cs-asr) (CC BY-NC 4.0).
The base model is OpenAI's
[Whisper large-v3-turbo](https://huggingface.co/openai/whisper-large-v3-turbo) (MIT). The conversion
uses [transcribe.cpp](https://github.com/anomalyco/transcribe.cpp).

## Licenses

The code here is [MIT](LICENSE). The model is not part of this repository. It is licensed
[CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/), so the model and files converted
from it are for non-commercial use only.

This project is not affiliated with Hex or AI Lab.
