"""Read matched local Chrome and Windows runs, preserving individual trial values."""
import argparse
import json
from pathlib import Path
from statistics import median


def compare(folder, loads, pressure, count, runs):
    def read(name):
        return json.loads((folder/(name+'.json')).read_text(encoding='utf-8-sig'))

    def subset(data, fields):
        return {key:data[key] for key in fields}

    def summarize(rows, keys):
        return {key:round(median(r[key] for r in rows),3) for key in keys}

    devices = set()
    modes = set()
    revisions = {}
    samples = {}
    totals = {}
    for target in ('A','B'):
        samples[target] = {}
        totals[target] = {}
        for cycle in ('cold','warm'):
            rows = []
            for index in range(1,count+1):
                d=read(f'{loads}{target}{index}-{cycle}')
                assert not d['errors'] and not d.get('lost')
                assert revisions.setdefault(target,d['version'])==d['version']
                modes.add(d.get('visible', True))
                devices.add((d['browser'], d['gl']['renderer']))
                rows.append(dict(**d['metrics'],submitted=d['programs']['submitted'],
                                 matched=d['programs']['matched']))
            samples[target][cycle] = rows
            totals[target][cycle] = summarize(rows,rows[0].keys())
        rows = []
        for index in range(1,runs+1):
            d=read(f'{pressure}{target}{index}')
            assert not d['errors'] and d['args']==['--','--replay','--crowd=120']
            assert d['version']==revisions[target]
            assert d['size']=={'width':1280,'height':720}
            modes.add(d.get('visible', True))
            devices.add((d['browser'],d['gl']))
            r=d['report']
            assert r['seed']==41037 and r['guns']==6 and r['peak_crowd']>=120 and r['elapsed']>=36
            row=subset(r,['average_fps','low_1pct_fps','p50_ms','p95_ms','p99_ms','p100_ms',
                          'frames','over_16_67ms','video_peak_mib','min_crowd','peak_crowd',
                          'peak_orbs','peak_batch','steps','kills','hp','elapsed'])
            rows.append(dict(**row,programs=d['programs']))
        samples[target]['pressure']=rows
        totals[target]['pressure']=summarize(rows,list(row))
        windows=read('win211' if target=='A' else 'win300')
        assert len(windows)>=2
        assert all(w['seed']==41037 and w['steps']==2319 and w['max']>=120 for w in windows)
        samples[target]['windows']=windows
        clock=['wall_ms','engine_ms','peak_working_bytes']
        totals[target]['windows']=summarize(windows,clock)
        paired = []
        for index in range(1,4):
            trial = read(f'paired{target}{index}')
            assert trial['seed']==41037 and trial['steps']==2319 and trial['max']==124
            assert trial['kills']==1557 and trial['orbs']==80
            paired.append(trial)
        samples[target]['paired']=paired
        totals[target]['paired']=summarize(paired,clock)
    if len(modes)!=1:
        raise ValueError('Do not compare visible and headless trials')
    if len(devices)!=1:
        raise ValueError(f'Browser or renderer mismatch {devices}')
    browser,renderer=devices.pop()
    assert revisions['A']=='d067557953094371b6ae83fa00da6f4894344986'
    assert revisions['B']!=revisions['A']
    return dict(revisions=revisions, browser=browser, visible=modes.pop(),
                renderer=renderer,medians=totals,trials=samples)


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--folder',type=Path,default=Path('output/playwright/v3'))
    parser.add_argument('--loads',default='menu')
    parser.add_argument('--pressure',default='load')
    parser.add_argument('--count',type=int,default=3)
    parser.add_argument('--runs',type=int,default=3)
    parser.add_argument('--out',type=Path,default=Path('output/playwright/v3/measurements.json'))
    opt=parser.parse_args()
    results=compare(opt.folder,opt.loads,opt.pressure,opt.count,opt.runs)
    opt.out.write_text(json.dumps(results,indent=2)+'\n',encoding='utf-8',newline='\n')
    print(json.dumps(results['medians'],indent=2))
