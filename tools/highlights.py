"""Cut the 1.0.0 showcase from the finished MovieWriter file. Python 3 + FFmpeg.
All offsets and lengths are 60 Hz frames relative to the first phase on the wave.
The last cue counts back from victory. No speed changes or added graphics.
"""
import argparse
import csv
import json
from pathlib import Path
import subprocess

CUTS = [
    ('TITLE', 0, 8, 108),
    ('FIGHT', 1, 240, 150),
    ('CHOICE', 1, 2, 90),
    ('SHOP', 1, 36, 144),
    ('FIGHT', 3, 605, 174),
    ('FIGHT', 3, 953, 114),
    ('FIGHT', 6, 502, 156),
    ('FIGHT', 9, 532, 174),
    ('FIGHT', 11, 874, 180),
    ('FIGHT', 14, 790, 168),
    ('FIGHT', 15, 40, 184),
    ('FIGHT', 15, 382, 160),
    ('CLEARED', 15, -355, 160),
    ('CLEARED', 15, -174, 172),
]


def render(movie, timeline, output):
    with timeline.open(encoding='utf-8-sig') as f:
        starts = {}
        for row in csv.DictReader(f):
            starts.setdefault((row['phase'],int(row['wave'])),int(row['frame']))
    argv = ['ffmpeg','-v','error','-xerror','-n','-filter_complex_threads','4']
    filters = []
    total = 0
    for i,(phase,wave,offset,frames) in enumerate(CUTS):
        start = starts[(phase,wave)] + offset
        total += frames
        print(i,phase,wave,'source frames',start,start+frames-1)
        argv += ['-ss', f'{start/60:.8f}', '-t',f'{(frames+3)/60:.8f}', '-threads','2','-i',movie]
        end = i == len(CUTS)-1
        tail = ',fade=t=out:s=%d:n=21' % (frames-22) if end else ''
        filters.append(f'[{i}:v:0]trim=end_frame={frames},setpts=PTS-STARTPTS{tail}[v{i}]')
        fade = 16800 if end else 1440
        filters.append(f'[{i}:a:0]atrim=end_sample={frames*800},asetpts=PTS-STARTPTS,'
                       f'afade=t=in:ss=0:ns=1440,afade=t=out:ss={frames*800-fade}:ns={fade}[a{i}]')
    pairs = ''.join(f'[v{i}][a{i}]' for i in range(len(CUTS)))
    filters.append(f'{pairs}concat=n={len(CUTS)}:v=1:a=1[outv][outa]')
    argv += ['-filter_complex',';'.join(filters),'-map','[outv]','-map','[outa]',
             '-map_metadata','-1','-map_chapters','-1','-c:v','libx264','-crf','20',
             '-pix_fmt','yuv420p','-colorspace','bt709','-color_trc','bt709','-color_primaries','bt709',
             '-preset','fast','-threads','8','-r','60','-c:a','aac','-b:a','192k','-movflags','+faststart',output]
    subprocess.run(argv,check=True)
    streams = json.loads(subprocess.check_output(
        ['ffprobe','-v','error','-show_streams','-of','json',output]))['streams']
    video,audio = streams[:2]
    assert int(video['nb_frames']) == total and video['r_frame_rate']=='60/1'
    assert abs(float(audio['duration'])-total/60)<0.025
    print(total,'frames',total/60,'seconds')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--movie',type=Path,default=Path('build/Voidfire-1.0.0-1080p60.mp4'))
    parser.add_argument('--timeline',type=Path,default=Path('output/movie-d/timeline.csv'))
    parser.add_argument('--output',type=Path,default=Path('build/Voidfire-1.0.0-Highlights.mp4'))
    args = parser.parse_args()
    render(args.movie,args.timeline,args.output)
