"""Create two isolated copies without caches. Never modifies the player's project."""
from pathlib import Path
from shutil import copytree, ignore_patterns
import subprocess
import sys

engine = sys.argv[1]
output = Path(sys.argv[2] if len(sys.argv) > 2 else 'output/arena-pairs').resolve()
output.mkdir(parents=True, exist_ok=False)
for width,depth in [(64,42),(68,46)]:
    project = output / str(width) / 'game'
    copytree('game', project, ignore=ignore_patterns('.godot'))
    target = project/'battle/world.gd'
    source = target.read_text(encoding='utf8')
    old = 'const ARENA := Vector2(68,46)'
    assert source.count(old) == 1
    target.write_text(source.replace(old, f'const ARENA := Vector2({width},{depth})'),encoding='utf8')
    script = Path('tools/arena_pairs.gd').resolve()
    for phase,args in [('import',['--headless','--import']), ('render',['--script',script,
            '--resolution','1920x1080','--windowed','--fixed-fps','10','--audio-driver','Dummy',
            '--disable-vsync','--quit-after','7800','--','--replay','--cycles=2',output])]:
        path = output / f'{phase}-{width}.log'
        with path.open('wb') as log:
            subprocess.run([engine,'--path',project,*args],stdout=log,stderr=subprocess.STDOUT,check=True)
        text = path.read_text(encoding='utf8')
        assert 'ERROR:' not in text
        if phase=='render':
            assert text.count('TRIAL ')==3
            print(text,flush=True)
