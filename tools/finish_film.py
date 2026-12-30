"""Join overlapping MovieWriter chapters with a cut at each new wave.
Python 3, ffmpeg and ffprobe. Run from repository root after capture_film.ps1.
Use --watch to encode completed chapters while later captures are still running.
"""
import argparse
import json
from pathlib import Path
import re
import subprocess
import time

SECTIONS = (1, 4, 7, 10, 13)
FPS = 60
AUDIO = 48000


def probe(path):
    proc = subprocess.run(['ffprobe', '-v', 'error', '-show_streams', '-of', 'json', path],
                          capture_output=True, check=True)
    return json.loads(proc.stdout)['streams']


def transcode(*args):
    subprocess.run(['ffmpeg', '-n', '-v', 'error', '-xerror', *args], check=True)


def section(folder, first):
    base = folder / f'wave{first}'
    log = base.with_suffix('.log').read_text(encoding='utf-8-sig')
    assert 'Done recording movie' in log
    errors = base.with_suffix('.err').read_text(encoding='utf-8-sig')
    assert 'ERROR:' not in errors and 'leaked' not in errors, errors
    avi = base.with_suffix('.avi')
    v, a = probe(avi)
    assert (v['width'], v['height'], v['r_frame_rate']) == (1920, 1080, '60/1')
    assert (a['channels'], int(a['sample_rate'])) == (2, AUDIO)
    frames = int(v['nb_frames'])
    assert int(a['nb_frames']) == frames * AUDIO // FPS
    replay = json.loads(re.search(r'(?m)^REPLAY (.*)', log)[1])
    assert replay['phase'] == ('CLEARED' if first == 13 else 'SHOP')
    assert replay['wave'] == min(first+3, 15)
    marks = [(int(m)-1, phase, int(w)) for m, phase, w in
             re.findall(r'MOVIE (\d+) (\w+) wave (\d+)', log)]
    assert marks[0][1:] == ('FIGHT', first)
    if first != 13:
        frames = next(t for t, phase, w in marks if w == first+3 and phase == 'FIGHT')
    elif replay['boss_phases'] != [0, 1, 2]:
        raise ValueError('Missing boss phases')
    mov = base.with_suffix('.mov')
    # AVI carries exactly 800 stereo PCM samples per frame. Short fades avoid
    # hard sample discontinuities between independently started music players.
    samples = frames * AUDIO // FPS
    af = (f'atrim=end_sample={samples},afade=t=in:ss=0:ns=1200,'
          f'afade=t=out:ss={samples-1200}:ns=1200')
    if not mov.exists():
        transcode('-i', avi, '-vf', f'trim=end_frame={frames},scale=in_range=full:out_range=tv:out_color_matrix=bt709',
                  '-af', af, '-c:v', 'libx264', '-crf', '21', '-threads', '8', '-preset', 'veryfast',
                  '-pix_fmt', 'yuv420p', '-colorspace', 'bt709', '-color_trc', 'bt709',
                  '-color_primaries', 'bt709', '-video_track_timescale', '60000',
                  '-c:a', 'pcm_s16le', mov)
    v, a = probe(mov)
    assert int(v['nb_frames']) == frames and int(a['nb_frames']) == samples, (v, a)
    return frames, [(t, phase, w) for t, phase, w in marks if t < frames]


def assemble(folder, destination, watch):
    pending = set(SECTIONS)
    data = {}
    start = time.monotonic()
    while pending:
        if time.monotonic() - start > 2700:
            raise TimeoutError(pending)
        for first in sorted(pending):
            out = folder / f'wave{first}.log'
            if not out.is_file() or 'Done recording movie' not in out.read_text(encoding='utf-8-sig',errors='replace'):
                if watch:
                    continue
                raise RuntimeError(f'Chapter {first} not ready')
            data[first] = section(folder, first)
            print('Encoded', first, data[first][0], flush=True)
            pending.remove(first)
        if pending:
            time.sleep(5)

    total = 0
    timeline = [(0, 'TITLE', 0)]
    paths = []
    for first in SECTIONS:
        frames, marks = data[first]
        timeline += [(total+t, phase, w) for t, phase, w in marks]
        paths.append(f"file 'wave{first}.mov'\nduration {frames/FPS:.9f}\n")
        total += frames
    assert sorted({w for _, p, w in timeline if p == 'FIGHT'}) == list(range(1, 16))
    assert sum(p == 'SHOP' for _,p,_ in timeline) == 14
    assert sum(p == 'CHOICE' for _,p,_ in timeline) == 13
    concat = folder / 'playlist.txt'
    concat.write_text(''.join(paths), encoding='utf-8')
    csv = 'frame,seconds,phase,wave\n' + ''.join(f'{t},{t/FPS:.4f},{p},{w}\n' for t,p,w in timeline)
    (folder / 'timeline.csv').write_text(csv, encoding='utf-8')
    labels = [(0, '月面夜市')]
    waves = set()
    for t, p, w in timeline:
        if p == 'FIGHT' and w not in waves:
            labels.append((t, '第 %02d 波' % w))
            waves.add(w)
        if p == 'CLEARED':
            labels.append((t, '夜市守住了'))
    chapters = folder / 'chapters.ffmeta'
    chapters.write_text(';FFMETADATA1\ntitle=体素肉鸽：虚空火力 · 月面夜市\n' + ''.join(
        f'[CHAPTER]\nTIMEBASE=1/60\nSTART={t}\nEND={end}\ntitle={name}\n'
        for (t,name),(end,_) in zip(labels, labels[1:]+[(total,'')])), encoding='utf-8')
    transcode('-f','concat','-safe','0','-i',concat,'-i',chapters,
              '-map','0:v:0','-map','0:a:0','-map_metadata','1','-map_chapters','1',
              '-c:v','copy','-c:a','aac','-b:a','192k','-movflags','+faststart',destination)
    v,a = probe(destination)[:2]
    assert int(v['nb_frames']) == total
    assert abs(float(a['duration']) - total/FPS) < 0.025
    print(total,'frames',total/FPS,'seconds',v['r_frame_rate'],v['avg_frame_rate'],
          'PCM to AAC',a['sample_rate'],a['channels'],'chapters',len(labels),flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--watch', action='store_true')
    parser.add_argument('--input', type=Path, default=Path('output/movie-d'))
    parser.add_argument('--output', type=Path, default=Path('build/Voidfire-1.0.0-1080p60.mp4'))
    opts = parser.parse_args()
    assemble(opts.input, opts.output, opts.watch)
