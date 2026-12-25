"""Convert the SraVaani Nepali-English .nemo checkpoint with transcribe.cpp's Parakeet converter.

The converter has no profile for this checkpoint, so this adds one. It also makes torch refuse
pickled code: a .nemo file is a pickle, and the converter would otherwise run whatever is in it.

Usage: convert_sravaani.py TRANSCRIBE_CPP_DIR MODEL.nemo OUT.gguf
"""
import functools
import importlib.util
import sys
from pathlib import Path

import torch

REPO = "ailabpvtltd/sravaani-nepali-english-codemix-asr"
SLUG = "parakeet-tdt_ctc-sravaani-ne-en"  # "tdt_ctc" tells the converter to drop the extra CTC head

tcpp, nemo, out = (Path(arg).resolve() for arg in sys.argv[1:])

unsafe_load = torch.load


@functools.wraps(unsafe_load)
def safe_load(*args, **kwargs):
    kwargs["weights_only"] = True
    return unsafe_load(*args, **kwargs)


torch.load = safe_load

spec = importlib.util.spec_from_file_location("convert_parakeet", tcpp / "scripts/convert-parakeet.py")
converter = importlib.util.module_from_spec(spec)
sys.modules[spec.name] = converter
spec.loader.exec_module(converter)

converter.VARIANT_PROFILES[SLUG] = {
    "variant": "tdt_ctc-sravaani-ne-en",
    "display_name": "SraVaani Nepali-English",
    "version": "v1",
    "size_label": "449M",
    "head_kind": "tdt",
    "expected_vocab_size": 5000,
    "languages": ["ne", "en"],
    "lang_detect": False,
    "prefer_direct_load": True,
    "author": "AI Lab Pvt. Ltd.",
    "organization": "ailabpvtltd",
    "license": "cc-by-nc-4.0",
    "license_name": "CC BY-NC 4.0",
    "license_link": "https://creativecommons.org/licenses/by-nc/4.0/",
}

# The converter picks the profile from the output folder's name.
folder = out.parent / SLUG
folder.mkdir(exist_ok=True)
converter.convert(str(nemo), folder / out.name, repo_id=REPO)
(folder / out.name).replace(out)
folder.rmdir()
