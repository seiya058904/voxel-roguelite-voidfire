"""Recompute frame-time percentiles and restart summaries from the supplied raw files."""
import csv
import json
from math import ceil
from pathlib import Path
from statistics import median
import sys

ROOT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path('docs/phase-c/raw')
MIB = 1048576


def read_csv(path):
    with path.open(encoding='utf-8-sig',newline='') as stream:
        return list(csv.DictReader(stream))


def output(path, columns, rows):
    with (ROOT / path).open('w', encoding='utf-8', newline='') as stream:
        writer = csv.writer(stream)
        writer.writerow(columns.split())
        writer.writerows(rows)


def percent(frames):
    a = sorted(frames)
    size = len(a)
    slow = a[-ceil(size/100):]
    return [size,round(1e6*size/sum(a),3), round(1e6*len(slow)/sum(slow),3),
            *(a[ceil(q*size/100)-1]/1000 for q in (50,95,99,100)), sum(n>16666 for n in a)]


def performance():
    rows=[]
    for label in ('matched-B','matched-C','Cbase','Cfinal0','Cfinal120','Cfinal240','Cfinal360'):
        data = json.loads((ROOT / (label+'.json')).read_bytes())
        frames = data['frame_us']
        stats = percent(frames)
        if 'frames' in data:
            assert stats[0] == data['frames']
            assert stats[3:7] == [data[k] for k in ['p50_ms','p95_ms','p99_ms','p100_ms']]
            assert abs(stats[1]-data['average_fps'])<0.001
            assert stats[-1] == data['over_16_67ms']
        else:
            assert data['steps']==1560 and data['crowd_before']==60
        memory = ROOT / (label+'.csv')
        mem = read_csv(memory) if memory.exists() else []
        high = [round(max(int(x[k]) for x in mem)/MIB,2) if mem else '' for k in
                ['peak_working_bytes','private_bytes']]
        video = data.get('video_peak_mib',data.get('video_bytes',0)/MIB)
        rows.append([label,*stats,data.get('peak_crowd',''),data.get('peak_orbs',''),
                     data['kills'],round(video,2),*high])
    output('frame-summary.csv','run n avg_fps low_1pct_fps p50_ms p95_ms p99_ms max_ms over_16666us peak_crowd peak_orbs kills vram_mib peak_ws_mib peak_private_mib',rows)
    print('Frames',*rows,sep='\n')


def restarts(label):
    path=ROOT / (label+'.json')
    if not path.exists(): return
    data=json.loads(path.read_bytes())
    mem=read_csv(ROOT/(label+'.csv')) if (ROOT/(label+'.csv')).exists() else []
    assert len(data['trace'])==data['cycles'] and data['shops']==data['cycles']*14
    assert all(row[1]>0 and row[5]==[0,1,2] for row in data['trace'])
    # Process samples start just before launch. Align clocks by their final observed
    # times, excluding the first/last 10 s per run for process memory medians.
    offset = int(mem[-1]['ms'])-data['wall_ms'] if mem else 0
    rows=[]
    for turn,hp,kills,duration,damage,phases in data['trace']:
        probes=[p for p in data['probes'] if p[1]==turn]
        lo,hi=probes[0][0],probes[-1][0]
        samples=[s for s in mem if lo+10000<=int(s['ms'])-offset<=hi-10000]
        memory=[round(median(int(s[key]) for s in samples)/MIB,3) if samples else ''
                for key in ('working_bytes','private_bytes')]
        properties=[median(p[k] for p in probes) for k in (5,6,7)]
        peaks=[round(max(p[k] for p in probes)/MIB,3) for k in (8,9)]
        rows.append([turn,hp,kills,round(duration,3),round(damage,4),lo,hi,len(probes),
                     *properties,*peaks,*memory])
    output(label+'-summary.csv','cycle hp kills game_s net_damage first_ms last_ms probes objects_med nodes_med resources_med vram_max_mib static_max_mib working_med_mib private_med_mib',rows)
    print(label,data['wall_ms'],*rows,sep='\n')


def first_use():
    path=ROOT/'first-use.csv'
    if not path.exists(): return
    frames=read_csv(path)
    report=[]
    events=set()
    for i,row in enumerate(frames):
        if not row['new_events']: continue
        batch=row['new_events'].split('|')
        assert not events.intersection(batch)
        events.update(batch)
        nearby=frames[i:i+6]
        report.append([i,row['elapsed_us'],row['fixture'],row['wave'],row['phase'],
                       row['delta_us'],max(int(r['delta_us']) for r in nearby),
                       *(max(int(r[k]) for r in nearby) for k in ('canvas','mesh','surface','draw','specialization')),
                       row['new_events']])
    assert all('gun-'+str(i) in events for i in range(10))
    assert all('foe-'+str(i) in events for i in range(14))
    assert 'CLEARED' in events
    output('first-use-summary.csv','frame elapsed_us fixture wave phase delta_us max_six_us canvas mesh surface draw specialization events',report)
    print('First appearances',len(events), 'groups',len(report),'max six frames above 16.67 ms')
    for item in report:
        if item[6]>16666: print(item)


if __name__=='__main__':
    performance()
    restarts('ten-restarts')
    restarts('endurance')
    first_use()
