"""Run every app's offline tests on the packaged code (pip install lupa pillow segno):  python tools/run_tests.py"""
import glob, os, shutil, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
subprocess.run([sys.executable, f'{ROOT}/look/build.py', '--plain'], check=True, stdout=subprocess.DEVNULL)
t = tempfile.mkdtemp(); shutil.copytree(f'{ROOT}/tools', f'{t}/tools'); bad = 0
for f in glob.glob(f'{ROOT}/tools/../xtpack.py'): shutil.copy(f, t)
for a in sorted(os.listdir(f'{ROOT}/build')):
    d = f'{t}/apps/{a}'; shutil.copytree(f'{ROOT}/src/{a}', d); shutil.copytree(f'{ROOT}/build/{a}', d, dirs_exist_ok=True)
    if glob.glob(f'{d}/test_*.py'): open(f'{d}/bundle.py', 'w').write('pass\n')       # already bundled, with the look on it
for a in sorted(os.listdir(f'{t}/apps')):
    for f in sorted(glob.glob(f'{t}/apps/{a}/test_*.py')):
        r = subprocess.run([sys.executable, f] + ([f'{ROOT}/src/bookworm/data'] if a == 'bookworm' else []), cwd=t, capture_output=True, text=True)
        print('ok  ' if r.returncode == 0 else 'FAIL', a, os.path.basename(f)); bad += r.returncode != 0
        if r.returncode: print((r.stdout + r.stderr)[-600:])
r = subprocess.run([sys.executable, f'{t}/tools/draw_test.py', f'{t}/apps'], cwd=t, capture_output=True, text=True); print(r.stdout + r.stderr[-600:]); bad += r.returncode != 0
r = subprocess.run([sys.executable, f'{t}/tools/touch_test.py', f'{t}/apps'], cwd=t, capture_output=True, text=True); print(r.stdout + r.stderr[-600:]); bad += r.returncode != 0
subprocess.run([sys.executable, f'{ROOT}/look/build.py'], check=True, stdout=subprocess.DEVNULL)
shutil.rmtree(t); sys.exit(bad)
