# hex-nepali

Dictate Nepanglish (Nepali mixed with English) in [Hex](https://github.com/anomalyco/hex), on your own
computer, and get Romanized Nepali:

| | |
|---|---|
| The model writes | मैले हिजो meeting मा भनेको थिएँ यो काम आज सक्नुपर्छ |
| Hex pastes | maile hijo meeting ma bhaneko thiye yo kaam aaja saknuparcha |

There are three parts:

- Two Nepali-English speech models by AI Lab, converted so that Hex can import them. Get them from
  GitHub or Hugging Face.
- `hex/romanize.ts` is a Hex transform that turns Devanagari into casual Roman spelling and
  leaves English alone. Skip it if you want Devanagari.
- `menubar/` is an optional pill at the top of the screen that shows which language is on.

Tested with Hex 3.9.1 on an Apple Silicon Mac.

## Choose a model

| | `turbo` | `sravaani` |
|---|---|---|
| Original | [Whisper large-v3-turbo](https://huggingface.co/ailabpvtltd/whisper-large-v3-turbo-nepali-english-codemix-asr) | [SraVaani](https://huggingface.co/ailabpvtltd/sravaani-nepali-english-codemix-asr) |
| Size in Hex | 886 MB | 524 MB |
| Word errors, AI Lab's test (original model) | 16.4% | 16.3% |
| On English words | **14.8%** | 18.8% |
| On Nepali words | 17.0% | **15.3%** |
| Word errors, our small test (converted model) | 31.1% | 29.4% |
| Time for our 33 clips, M4 Pro | 30 s | **6 s** |

Pick `turbo` if you use a lot of English, and `sravaani` if you speak mostly Nepali or want text
sooner. You can import both and swap between them.

Our test is 33 mixed clips (714 words) from the test split of
[saileshbro/nepali-cs-asr](https://huggingface.co/datasets/saileshbro/nepali-cs-asr). They are
YouTube lectures from only two channels, most of them full of math, so it is too small to say which
model is more accurate. Many of the errors are numbers and symbols written another way.

## Set up

The easy way: give this prompt to your coding agent (Claude Code, Codex, or another one that can run
commands on your Mac).

```
Set up Nepanglish dictation in Hex on my Mac following:
https://github.com/beprajwal/hex-nepali/blob/main/SETUP.md
```

Or do it yourself:

You need a Mac with Hex and its `hex` command.

### 1. Get this repository and a model

```sh
git clone https://github.com/beprajwal/hex-nepali
cd hex-nepali
```

Then download one model, from GitHub or Hugging Face. The files are identical, and neither needs an
account.

**From GitHub** ([release page](https://github.com/beprajwal/hex-nepali/releases/tag/models-v1)):

```sh
# turbo, 886 MB
curl -fL -o nepali-english-whisper-turbo-Q8_0.gguf https://github.com/beprajwal/hex-nepali/releases/download/models-v1/nepali-english-whisper-turbo-Q8_0.gguf

# or sravaani, 524 MB
curl -fL -o nepali-english-sravaani-Q8_0.gguf https://github.com/beprajwal/hex-nepali/releases/download/models-v1/nepali-english-sravaani-Q8_0.gguf
```

**From Hugging Face** ([turbo](https://huggingface.co/beprajwal/nepanglish-whisper-large-v3-turbo-GGUF),
[sravaani](https://huggingface.co/beprajwal/nepanglish-sravaani-GGUF)):

```sh
# turbo, 886 MB
curl -fL -o nepali-english-whisper-turbo-Q8_0.gguf https://huggingface.co/beprajwal/nepanglish-whisper-large-v3-turbo-GGUF/resolve/main/nepanglish-whisper-turbo-Q8_0.gguf

# or sravaani, 524 MB
curl -fL -o nepali-english-sravaani-Q8_0.gguf https://huggingface.co/beprajwal/nepanglish-sravaani-GGUF/resolve/main/nepanglish-sravaani-Q8_0.gguf
```

### 2. Import it into Hex

```sh
hex model import nepali-english-whisper-turbo-Q8_0.gguf --name "Nepanglish Whisper turbo"
hex model use custom-41a9c9c8e93a5804 --language ne

# or
hex model import nepali-english-sravaani-Q8_0.gguf --name "Nepanglish SraVaani"
hex model use custom-c6d13268c43551d8 --language ne
```

The id comes from the file's contents, so it is the same for everyone. Hex keeps its own copy, so you
can delete the download.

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

This makes Control+Command+N swap between Nepali and Parakeet English. Parakeet must already be
downloaded.

```sh
hex labs on model-switch-shortcut
hex settings set model_switch_other '{"model":"parakeet_unified_en","language":"en"}'
hex settings set model_switch_hotkey control+command+n
```

### 5. Optional: see which language is on

A small pill at the top of the screen shows the current dictation language: a red **ने** for Nepali
and a blue **EN** for English. It changes once the new model has loaded.

```sh
xcode-select --install       # only if you don't have the Command Line Tools
./menubar/install.sh
```

This builds the pill from `menubar/HexLanguage.swift`, starts it, and starts it again at every
login. It starts out left of the notch, or in the middle of the menu bar on a screen without one. Drag
it anywhere you like and it stays there. Click it to see which model is on or switch to any installed
one.

It works with any number of models. The shortcut from step 4 swaps between two, and the pill keeps
those two useful: pick SraVaani from the pill, and the shortcut then swaps between SraVaani and
English.

To stop it until the next login, choose **Quit**. To remove it:

```sh
./menubar/install.sh --uninstall
```

## Convert a model yourself

You don't need this to use the released files. It downloads AI Lab's original model from Hugging Face
(no account needed) and produces the same file, byte for byte:

```sh
./scripts/convert.sh turbo     # or: ./scripts/convert.sh sravaani
```

You need [uv](https://docs.astral.sh/uv/), git, the Xcode Command Line Tools, and about 8 GB of free
space. The result is a GGUF file in `work/`.

## Change a spelling

Romanized Nepali has no single standard. Add any word you spell differently to `EXCEPTIONS` in
`romanize.ts`; Hex reloads it when you save. Suffixes such as `को` and `लाई` still attach to it.

Run the tests with `npm test` (Node 22.18 or later).

## Limits

- Both models write lowercase English, no punctuation, and numbers as words.
- Hex can't show live words while you speak with either model. Text appears when you stop.
- The romanizer uses rules and a short exception list, so some words will look odd.

## Credit

The speech recognition is the work of Jeevan Neupane, Janardan Bhetwal, Kshitiz Paudel, Anup Aryal,
and Bipin Bashyal at [AI Lab Pvt. Ltd.](https://ailab.com.np/), Nepal. They collected the data and
trained both models. This repository only converts them for Hex and romanizes their output. If you
use either model, cite them:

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
The base models are OpenAI's
[Whisper large-v3-turbo](https://huggingface.co/openai/whisper-large-v3-turbo) (MIT) and ARTPARK-IISc's
[SraVaani-1.0](https://huggingface.co/ARTPARK-IISc/SraVaani-1.0). The conversion uses [transcribe.cpp](https://github.com/anomalyco/transcribe.cpp).

## Licenses

The code here is [MIT](LICENSE). The models are not: the originals and the converted files
are licensed [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/), so they are for
non-commercial use only, with credit to AI Lab. The conversion changed the file format, quantized the
weights to Q8_0, and left out SraVaani's extra CTC head.

This project is not affiliated with Hex or AI Lab.
