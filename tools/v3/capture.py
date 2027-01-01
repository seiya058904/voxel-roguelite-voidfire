"""Capture a separate local-only Web fixture build. No release hooks or edits."""
import argparse
import base64
import json
import io
import os
import re
import shutil
import subprocess
import tarfile
from pathlib import Path
from browser import instrument, launch, serve, sync_playwright

TOOLS = Path(__file__).resolve().parents[1]


def script(name):
    # Embed only the common fixture helpers needed by the release template.
    common = (TOOLS/'v2/review.gd').read_text(encoding='utf-8').split('func shot(')[0]
    common = common.replace('func _save() -> void:', '''func _ready() -> void:
        warmed = true
        super._ready()
    func _save() -> void:'''.replace('    ', '\t'))
    body = (TOOLS/'v3'/f'{name}.gd').read_text(encoding='utf-8').split('\n',1)[1]
    if name == 'ux':
        book = (TOOLS/'v2/book.gd').read_text(encoding='utf-8')
        common += book[book.index('func check('):book.index('func send(')]
    common = common.replace('extends SceneTree','extends Node').replace('func _initialize()', '''@onready var root := get_tree().root
func quit(code: int) -> void:
    JavaScriptBridge.get_interface("window").finished = code
    get_tree().quit(code)

func _ready()'''.replace('    ', '\t'))
    return (common + """func shot(label: String, wait := 2) -> void:
    await _frame(wait)
    var win := JavaScriptBridge.get_interface("window")
    win.captureFrame = label
    while win.captureFrame != "":
        await process_frame

""".replace('    ', '\t') + body).replace('await process_frame','await get_tree().process_frame')


def page_fixture(site, name, options):
    if not Path(site).is_dir():
        raise ValueError('Fixtures may only run against a local copy')
    html = (Path(site)/'index.html').read_text(encoding='utf-8')
    args = ['--',name,*options]
    html = html.replace('const engine = new Engine(', f'config.args = {json.dumps(args)}; const engine = new Engine(')
    return html


def prepare(folder, base):
    # Release templates don't run --script. Stage a standalone scene with
    # the normal game's geometry, lighting, UI and simulation.
    if folder.resolve() != (TOOLS.parent/'output/v3-temp/photo').absolute():
        raise ValueError('Use the dedicated temporary fixture directory')
    folder = folder.absolute()
    folder.mkdir(parents=True, exist_ok=True)
    src = folder/'game'
    if src.exists() and (src.resolve()!=src or not (src/'selection.gd').is_file()):
        raise FileExistsError(src)
    if base:
        if src.exists():
            raise FileExistsError('Use a fresh staging tree for an earlier revision')
        if not re.fullmatch('[0-9a-f]{7,40}',base):
            raise ValueError('Use a local commit SHA')
        data = subprocess.check_output(['git','archive',base,'game'])
        with tarfile.open(fileobj=io.BytesIO(data)) as archive:
            archive.extractall(folder,filter='data')
    else:
        shutil.copytree(TOOLS.parent/'game',src,dirs_exist_ok=True,ignore=shutil.ignore_patterns('.godot','baked'))
    (src/'main.tscn').write_text("""[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://selection.gd" id="1"]

[node name="Review" type="Node"]
script = ExtResource("1")
""",encoding='utf-8')
    for name in (['stills'] if base else ['stills','combat_stills','ux']):
        (src/(name+'.gd')).write_text(script(name),encoding='utf-8')
    (src/'selection.gd').write_text("""extends Node
func _ready() -> void:
    var scene := OS.get_cmdline_user_args()[0]
    add_child(load("res://"+scene+".gd").new())
""",encoding='utf-8')
    def godot(step, *args):
        log = folder/(step+'.log')
        run = subprocess.run([os.environ['GODOT_BIN'],'--headless','--path',str(src),
                              '--log-file',str(log.absolute()),*map(str,args)],stdout=subprocess.PIPE,
                             stderr=subprocess.STDOUT, encoding='utf-8',errors='replace')
        if run.returncode or re.search('^(?:SCRIPT |SHADER )?ERROR',run.stdout,re.M):
            raise RuntimeError(run.stdout[-2200:])
    godot('import','--import')
    bake = TOOLS/'v21/bake.gd'
    if base:
        bake = folder/'bake.gd'
        bake.write_bytes(subprocess.check_output(['git','show',base+':tools/v21/bake.gd']))
    godot('bake','--script',bake.absolute())
    godot('pack','--export-pack','Web',(folder/'fixture.pck').absolute())


def capture(site, name, folder, options, viewport, staging):
    body = page_fixture(site, name, options)
    folder.mkdir(parents=True,exist_ok=True)
    with serve(site) as url, sync_playwright() as p:
        browser = launch(p,'chrome')
        page = browser.new_page(viewport={'width':viewport,'height':viewport*9//16},has_touch=name=='ux')
        page.route(url, lambda r: r.fulfill(status=200,body=body,content_type='text/html; charset=UTF-8'))
        page.route('**/*.pck',lambda r:r.fulfill(path=staging/'fixture.pck',content_type='application/octet-stream'))
        errors = instrument(page)
        evidence = []
        def record(msg):
            if msg.type=='log':
                print(msg.text[:220],flush=True)
                evidence.append(msg.text)
        page.on('console',record)
        page.goto(url,wait_until='domcontentloaded')
        count = 0
        while not errors:
            page.wait_for_function("""window.captureFrame || window.finished !== undefined || document.querySelector('#status').innerText.includes('已结束')""",timeout=360000 if '--campaign' in options else 75000)
            label = page.evaluate('window.captureFrame')
            if not label:
                break
            assert re.fullmatch('[a-zA-Z0-9_-]+',label)
            data = page.locator('canvas').evaluate("c=>c.toDataURL('image/webp',.94).split(',')[1]")
            (folder/(label+'.webp')).write_bytes(base64.b64decode(data))
            print('Captured',label,flush=True)
            count += 1
            page.evaluate("window.captureFrame = ''")
        result = page.evaluate('window.finished')
        browser.close()
        (folder/(name+'.log')).write_text('\n'.join(evidence),encoding='utf-8')
        if errors or result != 0 or not count:
            raise RuntimeError('Visual checks failed: '+str(errors[:3]))


if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('site')
    ap.add_argument('scene',choices=['stills','combat_stills','ux'])
    ap.add_argument('folder',type=Path)
    ap.add_argument('--width',type=int,default=1920)
    ap.add_argument('--staging',type=Path,default=Path('output/v3-temp/photo'))
    ap.add_argument('--prepare',action='store_true')
    ap.add_argument('--base',help='Use game and baker from a local Git revision')
    args,options=ap.parse_known_args()
    if args.prepare:
        prepare(args.staging,args.base)
    capture(args.site,args.scene,args.folder,options,args.width,args.staging)
