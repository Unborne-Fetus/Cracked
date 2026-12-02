#!/usr/bin/env python3
"""Convert an authorized silent performance excerpt into Web/native atlases.

Usage: python tools/prepare_queen_opening_video.py path/to/authorized.mp4 --start 8.5
The source footage must correspond to the master recording. No network downloads.
"""
import argparse
import pathlib
import subprocess
import tempfile

parser=argparse.ArgumentParser()
parser.add_argument("video",type=pathlib.Path)
parser.add_argument("--start",type=float,default=0.0)
args=parser.parse_args()
if not args.video.is_file() or args.start<0:
    parser.error("supply an existing authorized video and nonnegative start")
root=pathlib.Path(__file__).resolve().parents[1]
out=root/"video"/"queen_opening"
out.mkdir(parents=True,exist_ok=True)
with tempfile.TemporaryDirectory() as tmp:
    pattern=str(pathlib.Path(tmp)/"sheet_%03d.png")
    subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-ss",str(args.start),"-i",str(args.video),"-t","8.0","-an","-vf","fps=12,scale=512:288:force_original_aspect_ratio=decrease,pad=512:288:(ow-iw)/2:(oh-ih)/2,tile=4x4","-start_number","0",pattern],check=True)
    sheets=sorted(pathlib.Path(tmp).glob("sheet_*.png"))
    if not sheets:
        raise RuntimeError("no frames were decoded")
    for existing in out.glob("sheet_*.png"):
        existing.unlink()
    for sheet in sheets:
        (out/sheet.name).write_bytes(sheet.read_bytes())
print(f"Prepared {len(sheets)} frame atlases in {out}; no audio included.")
