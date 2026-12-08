#!/usr/bin/env python3
"""Records a scripted tour of the app, with sound, in an iOS Simulator.

    tools/make-demo-video.py [--quick] [--output FILE] [--device NAME]

Needs Xcode with a Simulator runtime, plus `brew install xcodegen ffmpeg`. The tour is in
JazzScales/App/Demo.swift. The Simulator records the picture, the app records its own audio output,
and ffmpeg puts them together. It installs under a separate bundle id, so your settings are untouched.
Fails if the result has no sound.
"""
import argparse, json, os, re, shutil, signal, subprocess, sys, threading, time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUNDLE = "org.gkt.jazzscales.demo"


def run(*command, **options):
    result = subprocess.run(command, cwd=ROOT, capture_output=True, text=True, **options)
    if result.returncode:
        sys.exit(f"Failed: {' '.join(command)}\n{(result.stdout + result.stderr)[-3000:]}")
    return result.stdout.strip()


def find_device(name):
    runtimes = json.loads(run("xcrun", "simctl", "list", "devices", "available", "--json"))["devices"]
    phones = [d for runtime, devices in sorted(runtimes.items(), reverse=True) if "iOS" in runtime
              for d in devices if d["name"].startswith(name or "iPhone")]
    if not phones:
        sys.exit("No matching iPhone Simulator. See `xcrun simctl list devices available`.")
    exact = [d for d in phones if d["name"] == (name or "iPhone 17")]
    return (exact or phones)[0]


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--quick", action="store_true", help="a 30-second tour, to check that recording works")
    parser.add_argument("--output", type=Path, default=ROOT / "build/demo/jazz-scales-demo.mp4")
    parser.add_argument("--device", help="Simulator name (default: iPhone 17, else any iPhone)")
    args = parser.parse_args()
    for tool in ("xcodegen", "ffmpeg"):
        if not shutil.which(tool):
            sys.exit(f"{tool} is not installed: brew install {tool}")

    # A sleeping Mac stalls the Simulator's audio, which crashes the app. Stay awake until we exit.
    subprocess.Popen(["caffeinate", "-dimsu", "-w", str(os.getpid())])

    output = args.output.resolve()
    work = ROOT / "build/demo"
    work.mkdir(parents=True, exist_ok=True)
    output.parent.mkdir(parents=True, exist_ok=True)
    device = find_device(args.device)
    udid = device["udid"]

    print(f"Building for {device['name']}…", flush=True)
    run("xcodegen")
    run("xcodebuild", "-project", "JazzScales.xcodeproj", "-scheme", "JazzScales", "-configuration", "Debug",
        "-destination", f"id={udid}", "-derivedDataPath", str(work / "derived"),
        f"PRODUCT_BUNDLE_IDENTIFIER={BUNDLE}", "SWIFT_OPTIMIZATION_LEVEL=-O", "build")
    app = work / "derived/Build/Products/Debug-iphonesimulator/JazzScales.app"

    if device["state"] != "Booted":
        run("xcrun", "simctl", "boot", udid)
    run("xcrun", "simctl", "bootstatus", udid, "-b", timeout=600)
    subprocess.run(["xcrun", "simctl", "uninstall", udid, BUNDLE], capture_output=True)
    run("xcrun", "simctl", "install", udid, str(app))
    documents = Path(run("xcrun", "simctl", "get_app_container", udid, BUNDLE, "data")) / "Documents"

    print("Recording…", flush=True)
    video = work / "video.mov"
    recorder = subprocess.Popen(
        ["xcrun", "simctl", "io", udid, "recordVideo", "--codec=h264", "--force", str(video)],
        stderr=subprocess.PIPE, text=True)
    try:
        if not any("Recording started" in line for line in recorder.stderr):
            sys.exit("The Simulator did not start recording.")
        started = time.time()
        threading.Thread(target=recorder.stderr.read, daemon=True).start()
        run("xcrun", "simctl", "launch", udid, BUNDLE, "-demo", "quick" if args.quick else "full")
        done = documents / "done.txt"
        while not done.exists():
            if time.time() - started > 300:
                sys.exit("The tour did not finish within five minutes.")
            time.sleep(1)
        time.sleep(1)
    finally:
        recorder.send_signal(signal.SIGINT)
        recorder.wait(timeout=60)

    # Both clocks are this Mac's, so the audio starts this long after the picture.
    delay = max(0, round((float(done.read_text()) - started) * 1000))
    audio = documents / "audio.wav"
    levels = subprocess.run(["ffmpeg", "-i", str(audio), "-af", "volumedetect", "-f", "null", "-"],
                            capture_output=True, text=True).stderr
    peak = re.search(r"max_volume: (-?[\d.]+) dB", levels)
    run("ffmpeg", "-v", "error", "-y", "-i", str(video), "-i", str(audio),
        "-filter_complex", f"[0:v]fps=30,scale=720:-2[v];[1:a]adelay={delay}:all=1,apad[a]",
        "-map", "[v]", "-map", "[a]", "-c:v", "libx264", "-crf", "22", "-pix_fmt", "yuv420p",
        "-c:a", "aac", "-b:a", "160k", "-shortest", "-movflags", "+faststart", str(output))
    run("xcrun", "simctl", "uninstall", udid, BUNDLE)

    if not peak or float(peak.group(1)) < -40:
        sys.exit(f"The video was written to {output}, but its audio is silent.")
    seconds = float(run("ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(output)))
    print(f"Wrote {output}\n{seconds:.0f} s, audio peak {peak.group(1)} dB, audio delay {delay} ms")


if __name__ == "__main__":
    main()
