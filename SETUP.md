# Setup guide for coding agents

You are setting up Nepanglish (Nepali mixed with English) dictation in Hex on the user's Mac,
Linux, or Windows computer. Do the steps in order. Each one is safe to run again. Stop and tell the
user if a check fails.

Rules:

- Don't overwrite the user's Hex config or transforms. Merge into them.
- Ask before installing anything that isn't listed here.
- On Windows, use PowerShell, and write `curl.exe` instead of `curl`. Hex's config folder is
  `~/.config/hex` on every OS.
- Hex can only transcribe one thing at a time. Don't switch models while the user is dictating.

## 1. Ask the user

- **Which model?** `turbo` (886 MB) is better on English words. `sravaani` (524 MB) is better on
  Nepali words and about 5 times faster. If they aren't sure, suggest `turbo` for a lot of English and
  `sravaani` for mostly Nepali.
- **Romanized or Devanagari?** Skip step 4 for Devanagari.
- **Do they want to swap with English?** Skip step 5 if not.
- **On a Mac, do they want the on-screen pill that shows the language?** Skip step 6 if not, and on
  Linux and Windows.

Tell them the models are for non-commercial use only (CC BY-NC 4.0, by AI Lab Pvt. Ltd., Nepal).

## 2. Check Hex

```sh
hex --version && hex status
```

This guide was tested with Hex 3.9.1 on an Apple Silicon Mac, and on Ubuntu 24.04 without a microphone.
It has not been tested on Windows. If Hex is missing, ask the user before installing it:

- Mac (Apple Silicon): `brew install --cask anomalyco/tap/hex`
- Linux: `curl -fsSL https://anoma.ly/hex/install-linux.sh | sh`, or a package from
  https://github.com/anomalyco/hex#downloads
- Windows: the installer at https://anoma.ly/hex/download/windows-x64-setup (or
  `windows-arm64-setup`). Open a new terminal afterwards so that `hex` is found.

Then run `hex start`. The user has to finish Hex's first run and
allow the microphone themselves, and Accessibility on a Mac. On a Mac, `hex status` shows
`Permissions  ready` when that is done.

On Linux without a Vulkan driver, and on Windows ARM64, Hex runs models on the CPU. Suggest `sravaani`
there.

## 3. Get the model

```sh
git clone https://github.com/beprajwal/hex-nepali   # or: git -C hex-nepali pull
cd hex-nepali
```

Download the chosen model. If one source fails, use the other; the files are identical.

| | `turbo` | `sravaani` |
|---|---|---|
| File | `nepali-english-whisper-turbo-Q8_0.gguf` | `nepali-english-sravaani-Q8_0.gguf` |
| GitHub | `https://github.com/beprajwal/hex-nepali/releases/download/models-v1/nepali-english-whisper-turbo-Q8_0.gguf` | `https://github.com/beprajwal/hex-nepali/releases/download/models-v1/nepali-english-sravaani-Q8_0.gguf` |
| Hugging Face | `https://huggingface.co/beprajwal/nepanglish-whisper-large-v3-turbo-GGUF/resolve/main/nepanglish-whisper-turbo-Q8_0.gguf` | `https://huggingface.co/beprajwal/nepanglish-sravaani-GGUF/resolve/main/nepanglish-sravaani-Q8_0.gguf` |
| SHA-256 | `41a9c9c8e93a580448d11ecc7e08b5e55d71bf7c7bffdbc62cdfc7da2e0cb0e3` | `c6d13268c43551d8e224b03f6a47bdd29730ec17eb15f93436426afa98435f57` |
| Hex id | `custom-41a9c9c8e93a5804` | `custom-c6d13268c43551d8` |
| Name | `Nepanglish Whisper turbo` | `Nepanglish SraVaani` |

```sh
curl -fL -o FILE URL
shasum -a 256 FILE          # must match the table; don't import it if it doesn't
                            # Linux: sha256sum FILE, Windows: Get-FileHash FILE
hex model import FILE --name "NAME"
hex model use HEX_ID --language ne
```

Hex keeps its own copy, so delete the download afterwards.

## 4. Add the romanizer

If `~/.config/hex/hex.config.ts` doesn't exist:

```sh
hex commands init
cp hex/romanize.ts hex/hex.config.ts ~/.config/hex/   # PowerShell: put a comma between the two files
```

If it exists, read it first. Copy only `hex/romanize.ts`, and add the import and the `romanize-nepali`
entry from `hex/hex.config.ts` to the user's file. If it is Hex's untouched starter, you can replace it.

Then check it and turn it on, keeping any transforms that are already on:

```sh
hex commands check
hex settings set dictation_processing.default_mode "$(hex settings get dictation_processing.default_mode |
  jq -c '.transformations = ((.transformations // []) - ["romanize-nepali"] + ["romanize-nepali"])')"
```

Without `jq`, or on Windows, ask the user to select **Romanize Nepali** in Hex's Output pane instead.

## 5. Add a shortcut to swap with English

`hex model install` also switches to the model it downloads, so switch back to Nepali after it.

```sh
hex model list | grep parakeet_unified_en                 # installed already?
hex model install parakeet_unified_en                     # only if not; 731 MB
hex model use HEX_ID --language ne
hex labs on model-switch-shortcut
hex settings set model_switch_other '{"model":"parakeet_unified_en","language":"en"}'
hex settings set model_switch_hotkey control+command+n    # Mac; ask first if they already have one set
hex settings set model_switch_hotkey control+alt+n        # Linux and Windows instead
```

- PowerShell can drop the quotes in the `model_switch_other` command. Check with
  `hex settings get model_switch_other`. If it isn't set, ask the user to pick the other model in Hex
  under Labs › Model switch shortcut.
- On Wayland the desktop decides whether Hex gets the key. If it doesn't, help the user bind a key to
  `hex model switch` in their desktop's keyboard settings.

## 6. Add the language pill (Mac only)

It needs the Xcode Command Line Tools. If `xcode-select -p` fails, ask the user to run
`xcode-select --install`.

```sh
./menubar/install.sh
```

## 7. Check it

```sh
hex status          # Model shows the Nepali model and (ne)
hex model switch    # if you did step 5: swaps to English; run it again to swap back
```

Ask the user to dictate a mixed sentence into any text field, such as "maile hijo meeting ma bhaneko
thiye". Then tell them:

- The step 5 shortcut swaps between Nepali and English.
- On a Mac, clicking the pill shows every model, and dragging it moves it. On Linux and Windows, Hex's
  tray menu lists the models.
- To undo: pick another model in Hex, and on a Mac run `./menubar/install.sh --uninstall`.
