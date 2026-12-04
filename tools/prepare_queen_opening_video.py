#!/usr/bin/env python3
"""Prepare an authorized local performance clip for Web and desktop.

--start is the matching point in the source video. --song-time is the
corresponding point in the game's recording. No video audio is included.
"""
import argparse
import json
import math
import pathlib
import subprocess
import tempfile

FPS = 12
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("video", type=pathlib.Path)
parser.add_argument("--start", type=float, default=0.0)
parser.add_argument("--song-time", type=float, default=8.5)
parser.add_argument("--duration", type=float, default=23.0)
parser.add_argument("--output", type=pathlib.Path,
                    default=pathlib.Path(__file__).resolve().parents[1] / "video" / "queen_opening")
args = parser.parse_args()
if not args.video.is_file() or not all(map(math.isfinite, (args.start, args.song_time, args.duration))):
    parser.error("supply an existing video and finite timestamps")
if args.start < 0 or args.song_time < 0 or not 0.1 <= args.duration <= 42.0:
    parser.error("start times must be nonnegative and duration 0.1–42 seconds")

cmd = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-threads", "1", "-filter_threads", "1"]
with tempfile.TemporaryDirectory() as tmp:
    scratch = pathlib.Path(tmp)
    frames = scratch / "frame_%04d.png"
    subprocess.run(cmd + ["-ss", str(args.start), "-i", str(args.video), "-t", str(args.duration),
                         "-an", "-vf", "fps=12,scale=512:288:force_original_aspect_ratio=decrease,"
                         "pad=512:288:(ow-iw)/2:(oh-ih)/2", "-threads", "1",
                         "-start_number", "0", str(frames)], check=True)
    count = len(list(scratch.glob("frame_*.png")))
    if not count:
        raise RuntimeError("no frames were decoded")
    subprocess.run(cmd + ["-framerate", str(FPS), "-start_number", "0", "-i", str(frames),
                         "-vf", "tile=4x4", "-threads", "1", "-start_number", "0",
                         str(scratch / "sheet_%03d.png")], check=True)
    sheets = sorted(scratch.glob("sheet_*.png"))
    if len(sheets) != math.ceil(count / 16):
        raise RuntimeError("unexpected sheet count")
    args.output.mkdir(parents=True, exist_ok=True)
    for sheet in sheets:
        target = args.output / (sheet.name + ".pending")
        target.write_bytes(sheet.read_bytes())
        target.replace(args.output / sheet.name)
    for old in set(args.output.glob("sheet_*.png")) - {args.output / sheet.name for sheet in sheets}:
        old.unlink()
    manifest = args.output / "manifest.pending"
    manifest.write_text(json.dumps({"schema": 1, "recording_start": args.song_time,
                                   "fps": FPS, "frame_count": count}) + "\n")
    manifest.replace(args.output / "manifest.json")
print(f"Prepared {count} video frames in {len(sheets)} atlas sheets. No audio included.")
