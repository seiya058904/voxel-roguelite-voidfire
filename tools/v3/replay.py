"""Supply the shipped replay arguments to an unmodified local Web game pack."""
import argparse
import json
import os
import re
from pathlib import Path

from browser import instrument, launch, serve, sync_playwright


# Optional diagnostics are isolated to the local test page. Never time a
# benchmark with these wrappers installed.
PROBE = """
window.stalls = [];
for (const name of ['getProgramParameter','getShaderParameter','linkProgram',
                    'compileShader','getBufferSubData','readPixels','finish','getError']) {
    const proto = WebGL2RenderingContext.prototype;
    const original = proto[name];
    proto[name] = function(...args) {
        const t=performance.now();
        const result=original.apply(this,args);
        const duration=performance.now()-t;
        if (duration>25) stalls.push([Math.round(t),name,Math.round(duration)]);
        return result;
    };
}
let previous=0;
requestAnimationFrame(function frame(){
    const now=performance.now();
    if (previous && now-previous>100) {
        const {matched,missed,submitted}=window.VoidfirePrograms?.stats||{};
        stalls.push([Math.round(previous),'gap',Math.round(now-previous),matched,missed,submitted]);
        if (now-previous>350) console.log('STALL '+JSON.stringify(stalls.slice(-4)));
    }
    previous=now;
    requestAnimationFrame(frame);
});
"""


def replay(site, name, mode, folder, no_encounters=False, trace=False):
    options = {'crowd':['--crowd=120'], 'showcase':['--record'], 'campaign':['--fast']}
    args = ['--','--replay',*options[mode]]
    html = (site/'index.html').read_text(encoding='utf-8')
    marker = 'const engine = new Engine('
    assert html.count(marker) == 1
    body = html.replace(marker, f'config.args = {json.dumps(args)}; '+marker)
    if no_encounters:
        # Keep the 12-second retirement, skip the second catalogue only.
        body, hits = re.subn(r"VoidfirePrograms\?\.encounters\('[^']*'\)",
                             "VoidfirePrograms?.encounters('')", body)
        assert hits==1
    folder.mkdir(exist_ok=True,parents=True)
    with serve(str(site)) as url, sync_playwright() as p:
        browser = launch(p,'chrome')
        campaign = mode=='campaign'
        size = {'width':844,'height':390} if campaign else {'width':1280,'height':720}
        page = browser.new_page(viewport=size,has_touch=campaign,is_mobile=campaign,
                                device_scale_factor=2 if campaign else 1)
        errors = instrument(page)
        if trace:
            page.add_init_script(PROBE)
            page.on('console',lambda msg:print(msg.text,flush=True) if msg.text.startswith('STALL ') else None)
        page.add_init_script("""const log = console.log.bind(console);
            console.log = (...args) => {
                const line = args.join(' ');
                if (line.startsWith('REPLAY ')) window.result = JSON.parse(line.slice(7));
                log(...args);
            };""")
        page.route(url,lambda r:r.fulfill(status=200,body=body,content_type='text/html; charset=UTF-8'))
        page.goto(url,wait_until='domcontentloaded')
        page.wait_for_function('trace.ready.length', timeout=120000)
        # A real gesture unlocks audio. Don't change any settings, quality or game state.
        if campaign:
            page.touchscreen.tap(413,180)
        else:
            page.keyboard.press('Shift')
        page.wait_for_function('window.result != null',timeout=450000 if campaign else 160000)
        snapshot = page.evaluate("""() => ({report:result, browserFrames:trace.frames.length,
            titleMs:trace.ready[0], gl: trace.gl.renderer, programs:window.VoidfirePrograms?.stats,
            version:document.querySelector('meta[name=revision]').content,
            settings: [window.VoidfireWeb.touch,window.VoidfireWeb.economy]})""")
        snapshot.update(errors=errors,browser=browser.version,size=size,args=args,
                        skip_encounters=no_encounters,visible=os.getenv("VOIDFIRE_VISIBLE")=="1")
        if trace:
            snapshot['stalls']=page.evaluate('stalls')
        browser.close()
    (folder/(name+'.json')).write_text(json.dumps(snapshot,indent=2),encoding='utf-8')
    r=snapshot['report']
    print(name,r,flush=True)
    assert not errors, errors
    assert r['guns']==6 and r['frames']>0
    if campaign:
        assert r['phase']=='CLEARED' and r['wave']==15 and r['shops']==14 and r['boss_phases']==[0,1,2]
    elif mode=='crowd':
        assert r['peak_crowd']>=120 and r['elapsed']>=36


if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('site',type=Path)
    ap.add_argument('name')
    ap.add_argument('mode',choices=['crowd','showcase','campaign'])
    ap.add_argument('--out',type=Path,default=Path('output/playwright/v3'))
    ap.add_argument('--no-encounters', action='store_true')
    ap.add_argument('--trace', action='store_true',help='Record long WebGL calls and frame gaps')
    opt=ap.parse_args()
    replay(opt.site,opt.name,opt.mode,opt.out,opt.no_encounters,opt.trace)
