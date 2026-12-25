"""Rewrite a BF16 safetensors file as F32. Hex on Metal can't run BF16 weights."""
import sys

from safetensors.torch import load_file, save_file

source, target = sys.argv[1:]
tensors = {name: t.float().contiguous() for name, t in load_file(source).items()}
save_file(tensors, target, metadata={"format": "pt"})
