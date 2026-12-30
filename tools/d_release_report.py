"""Recalculate the release measurements using only the Python 3 standard library.

Run from the repository root. Set --folder to the directory containing the raw
data to review another run. Frame times are in microseconds unless noted.
"""
import argparse
import csv
import gzip
import json
import math
from pathlib import Path
from statistics import mean, median

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--folder', type=Path, default=Path('docs/phase-d/release/d3d12'))
raw = parser.parse_args().folder
MIB = 1024**2


def read(name):
    path = raw / name
    if not path.is_file():
        path = raw / (name+'.gz')
    with (gzip.open if path.suffix == '.gz' else open)(path, 'rt', encoding='utf-8-sig') as f:
        return json.load(f) if name.endswith('.json') else list(csv.DictReader(f))


def describe(intervals):
    a = sorted(intervals)
    return (f"n={len(a)}  fps={1e6/mean(a):.2f}  p50/p95/p99/max ms=" +
            '/'.join(f'{a[math.ceil(q*len(a))-1]/1000:.3f}' for q in (.5,.95,.99,1)) +
            f"  >16666us={sum(n > 16666 for n in a)}")


def timed():
    for key in ('B','C'):
        p = raw / f'historical-matched-{key}.json'
        if p.exists():
            print('Historical', key, describe(read(p.name)['frame_us']))
    for key in 'CD':
        rates = []
        for i in (1,2,3):
            d = read(f'matched-{key}-{i}.json')
            assert (d['steps'],d['crowd_before'],d['guns'],d['wave']) == (1560,60,6,3)
            print('Matched',key,i,describe(d['frame_us']), 'kills',d['kills'],'peak orbs',d['peak_orbs'])
            rates.append(1e6/mean(d['frame_us']))
        print('Median of the three average rates',key,round(median(rates),2))
    for i in (0,120,240,360):
        for key in 'CD':
            base = f'pressure-{key}-{i}'
            d = read(base+'.json')
            assert (d['crowd_floor'],d['seed'],d['guns']) == (i,41037,6)
            assert abs(d['average_fps']-1e6/mean(d['frame_us'])) < .001
            mb = max(int(r['peak_working_bytes']) for r in read(base+'.csv'))/MIB
            print('Pressure',i,key,describe(d['frame_us']), 'min/peak',d['min_crowd'],d['peak_crowd'],
                  'kills',d['kills'], 'peak batch', d['peak_batch'],
                  f'peak working/video MiB={mb:.1f}/{d["video_peak_mib"]:.1f}')
    for key in 'CD':
        d = read(f'clock-{key}-1.json')
        trace = read(f'clock-{key}-1.json.csv')
        print('Clock diagnostic', key, describe(d['frame_us']), 'kills',d['kills'],
              'median pulses',median(int(row['pulses']) for row in trace),
              'effect update calls',len(trace))
        rows = read(f'cpu-{key}-1.json.csv')
        print('Instrumented',key,'frames',len(rows),'steps',sum(int(r['step_us'])>0 for r in rows))
        for field in ('step_us','process_us','canvas_us','draw_us','viewport_gpu_ms','primitives','draw_calls'):
            values = [float(r[field]) for r in rows if field!='step_us' or int(r[field])>0]
            print(field, 'mean',round(mean(values),3))


def startup():
    for key in 'CD':
        if (raw/'startup.csv').is_file():
            print('Fresh process to exit (4 frames) ms',key,
                  [int(r['milliseconds']) for r in read('startup.csv') if r['build']==key])
        for i in (1,2):
            name = f'shop-{key}-{i}.csv'
            rows = read(name)
            times = read(name+'.timing')
            print('Title elapsed us',key,i,rows[0]['elapsed_us'])
            for event in ('FIGHT','CHOICE','SHOP'):
                j = next(j for j,row in enumerate(rows) if row['phase']==event)
                assert times[j-1]['frame']==rows[j]['frame']
                print(event,'first us',rows[j]['delta_us'],'max next six incl first',
                      max(int(row['delta_us']) for row in rows[j:j+6]),'draws',times[j-1]['redraws'])
    for name in ('historical-first-use.csv','resources-C-1.csv','resources-D-1.csv'):
        if not (raw/name).exists():
            continue
        rows = read(name)
        marks = {event for row in rows for event in row['new_events'].split('|')}
        assert all('gun-'+str(i) in marks for i in range(10))
        assert all('foe-'+str(i) in marks for i in range(14))
        print(name,'all 10 guns and 14 foes including the supplementary fixture')
        live = [r for r in rows if r['fixture']=='0']
        print('Campaign including menus',describe([int(r['delta_us']) for r in live[1:]]))
        for r in sorted(live, key=lambda r:int(r['delta_us']), reverse=True)[:5]:
            print('frame',r['frame'],'wave',r['wave'],r['phase'],r['delta_us'],r['new_events'] or '-')
        for event in ('FIGHT','CHOICE','SHOP','foe-13','CLEARED'):
            row = next(r for r in live if event in r['new_events'].split('|'))
            print(event, row['frame'], row['delta_us'])
        print('First and final pipeline counters')
        for r in (live[0],live[-1]):
            print(*(r[key] for key in ('canvas','mesh','surface','draw','specialization')))


def endurance(name):
    run = read(name+'.json')
    samples = read(name+'.csv')
    n = run['cycles']
    assert run['wave']==15 and run['phase']=='CLEARED' and run['shops']==14*n and len(run['trace'])==n
    assert all(t[1]>0 and t[5]==[0,1,2] for t in run['trace'])
    print(name,n,'runs, elapsed ms',run['wall_ms'],'shops',run['shops'],'upgrades',run['choices'])
    print('replay seeds',run['seed'],'distinct outcomes',len({tuple(t[1:5]) for t in run['trace']}))
    for field in ('working_bytes','private_bytes','peak_working_bytes'):
        print(field,'peak MiB',round(max(int(r[field]) for r in samples)/MIB,2))
    print('process samples',len(samples),'engine probes',len(run['probes']))
    # A process stopwatch includes engine startup. Use each stream's own clock
    # and group Windows samples by wall-clock minutes, not a presumed wave.
    for k in sorted(set(int(r['ms'])//600000 for r in samples)):
        block = [r for r in samples if int(r['ms'])//600000 == k]
        print('minute',k*10,'median working/private MiB',
              *(round(median(int(r[f]) for r in block)/MIB,2) for f in ('working_bytes','private_bytes')))
    for k in range(1,n+1):
        probes = [p for p in run['probes'] if p[1]==k]
        print('run', k,'hp/kills',run['trace'][k-1][1:3],
              'max objects/nodes/resources',*(int(max(p[i] for p in probes)) for i in (5,6,7)),
              'peak sampled video MiB',round(max(p[8] for p in probes)/MIB,2))


if __name__ == '__main__':
    if not raw.is_dir():
        parser.error(f'Cannot find {raw}')
    if (raw/'matched-C-1.json').exists():
        timed()
        startup()
    else:
        print('No paired throughput series in this folder. See release/raw for the Vulkan series.')
    for log in sorted(raw.glob('failed-*.log*')):
        print('Incomplete process, excluded from timing summaries:',log.name)
    for sample in ('single-D','endurance-D','endurance-logic'):
        if (raw/(sample+'.json')).exists() or (raw/(sample+'.json.gz')).exists():
            endurance(sample)
