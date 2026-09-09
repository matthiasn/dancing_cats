"""Capture deterministic native GPU frames outside the repository.

Build first: fvm flutter build linux --debug \
    -t lib/features/waterfront_3d/waterfront_3d_main.dart
Run: python3 tools/waterfront_3d/capture.py /tmp/waterfront-captures
Requires Pillow and python-xlib, and a real X11/XWayland display.
"""
import argparse
import os
from pathlib import Path
import platform
import subprocess
import time

from PIL import Image
from Xlib import X, display


def window_for_pid(root, pid, atom):
    for window in root.query_tree().children:
        try:
            prop = window.get_full_property(atom, X.AnyPropertyType)
            if prop is not None and prop.value[0] == pid:
                if window.get_attributes().map_state == X.IsViewable:
                    return window
            match = window_for_pid(window, pid, atom)
            if match is not None:
                return match
        except Exception:
            continue
    return None


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path)
    parser.add_argument('--times', default='0,12,20,27,42')
    parser.add_argument('--controls', action='store_true')
    parser.add_argument('--native-size', action='store_true',
                        help='Keep the initial window size to avoid a GPU resize during capture')
    args = parser.parse_args()
    repo = Path(__file__).resolve().parents[2]
    output = args.output.resolve()
    if output == repo or repo in output.parents:
        parser.error('Capture output must be outside the repository')
    output.mkdir(parents=True, exist_ok=True)
    arch = 'arm64' if platform.machine() in ('aarch64', 'arm64') else 'x64'
    binary = repo / f'build/linux/{arch}/debug/bundle/dancing_cats'
    if not binary.exists():
        parser.error(f'Build the debug Linux harness first: {binary}')
    connection = display.Display()
    root = connection.screen().root
    atom = connection.intern_atom('_NET_WM_PID')
    try:
        for seconds in (float(value) for value in args.times.split(',')):
            stem = f'waterfront-{seconds:05.1f}'
            log_path = output / f'{stem}.log'
            env = dict(os.environ, GDK_BACKEND='x11', GDK_SCALE='1', GDK_DPI_SCALE='1',
                       FLUTTER_ENGINE_SWITCHES='1',
                       FLUTTER_ENGINE_SWITCH_1='enable-flutter-gpu',
                       WATERFRONT_TIME=str(seconds),
                       WATERFRONT_HIDE_CONTROLS='0' if args.controls else '1')
            with log_path.open('w') as log:
                process = subprocess.Popen([str(binary)], env=env, cwd=repo,
                                           stdout=log, stderr=subprocess.STDOUT)
                try:
                    deadline = time.monotonic() + 50
                    window = None
                    while time.monotonic() < deadline:
                        text = log_path.read_text()
                        if process.poll() is not None or 'WATERFRONT_ERROR' in text:
                            raise RuntimeError(f'Capture failed; inspect {log_path}\n{text[-3000:]}')
                        window = window_for_pid(root, process.pid, atom)
                        if window is not None and 'WATERFRONT_READY' in text:
                            break
                        time.sleep(0.1)
                    else:
                        raise RuntimeError(f'No ready GPU window; inspect {log_path}')
                    if not args.native_size:
                        window.configure(width=1600, height=900)
                    connection.sync()
                    # New skinned pipelines can need longer on the VM's first
                    # run. Wait for presented pixels, never accept a blank frame.
                    time.sleep(3)
                    presentation_deadline = time.monotonic() + 45
                    while True:
                        geometry = window.get_geometry()
                        raw = window.get_image(0, 0, geometry.width, geometry.height,
                                               X.ZPixmap, 0xffffffff)
                        image = Image.frombytes('RGB', (geometry.width, geometry.height),
                                                raw.data, 'raw', 'BGRX')
                        if image.entropy() >= 3:
                            break
                        if process.poll() is not None or time.monotonic() >= presentation_deadline:
                            raise RuntimeError(f'Blank/loading frame; inspect {log_path}')
                        time.sleep(1)
                    text = log_path.read_text()
                    if 'WATERFRONT_ERROR' in text or 'Exception' in text:
                        raise RuntimeError(f'Render error; inspect {log_path}')
                    path = output / f'{stem}.png'
                    image.save(path)
                    print(path, flush=True)
                finally:
                    process.terminate()
                    try:
                        process.wait(timeout=5)
                    except subprocess.TimeoutExpired:
                        process.kill()
                        process.wait()
    finally:
        connection.close()


if __name__ == '__main__':
    main()
