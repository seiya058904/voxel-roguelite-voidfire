"""Local Chrome landscape QA against the exported game, with real browser touches."""
import argparse
import json
from pathlib import Path

from browser import instrument, launch, serve, sync_playwright

DB = """async value => {
    const db = await new Promise((resolve,reject)=>{
        const r = indexedDB.open('voxel-roguelite-voidfire',1);
        r.onsuccess = ()=>resolve(r.result);
        r.onerror = ()=>reject(r.error);
    });
    try {
        return await new Promise((resolve,reject)=>{
            const t = db.transaction('settings', value ? 'readwrite' : 'readonly');
            const store = t.objectStore('settings');
            const req = value ? store.put(value,'preferences.cfg') : store.get('preferences.cfg');
            t.oncomplete = ()=>resolve(req.result);
            t.onabort = ()=>reject(t.error);
        });
    } finally { db.close(); }
}"""


def run(browser, url, out, zoom):
    context = browser.new_context(viewport={'width':844,'height':390},device_scale_factor=2,
                                  has_touch=True,is_mobile=True)
    page = context.new_page()
    errors = instrument(page)
    page.add_init_script("""window.events = [];
        window.addEventListener('blur',()=>events.push(['blur',document.hidden,null]));
        for (const name of ['visibilitychange','pointercancel','touchstart','touchend','touchcancel'])
            document.addEventListener(name,e=>events.push([name,document.hidden,e.touches?.length]),true);""")
    client = context.new_cdp_session(page)
    data = {'browser':browser.version,'rectangles':[]}

    def start():
        page.goto(url,wait_until='domcontentloaded')
        if 'revision' not in data:
            page.wait_for_timeout(220)
            shot('loading')
        page.wait_for_function('trace.ready.length',timeout=95000)
        page.wait_for_timeout(550)
        assert page.evaluate('VoidfireWeb.touch') and not errors, errors

    def shot(name):
        page.screenshot(path=out/(name+'.png'),scale='css')
        print(name,flush=True)

    def pos(x,y):
        rect = page.locator('canvas').bounding_box()
        return [rect['x']+x/1920*rect['width'],rect['y']+y/1080*rect['height']]

    def tap(x,y):
        page.touchscreen.tap(*pos(x,y))
        page.wait_for_timeout(320)

    def contact(kind,*points,first=10):
        touches = []
        for i,point in enumerate(points):
            x,y = pos(*point)
            touches.append({'id':first+i,'x':x,'y':y})
        client.send('Input.dispatchTouchEvent',{'type':'touch'+kind,'touchPoints':touches})
        page.wait_for_timeout(130)

    def size(width,height):
        page.set_viewport_size(dict(width=width,height=height))
        page.wait_for_timeout(450)
        box = page.locator('canvas').bounding_box()
        assert abs(box['width']/box['height'] - 16/9) < .003, box
        assert box['x'] >= -.1 and box['y'] >= -.1 and box['x']+box['width'] <= width+.1
        assert box['y']+box['height'] <= height+.1
        data['rectangles'].append([width,height,box])

    start()
    data['revision'] = page.locator('meta[name=revision]').get_attribute('content')
    shot('title')
    tap(619,866)
    shot('book')
    tap(1720,83)
    tap(1576,96)
    settings = page.evaluate(DB)
    assert settings and 'muted=true' in settings,settings
    start()
    assert page.evaluate('VoidfireWeb.preferences') == settings
    tap(303,866)
    page.wait_for_function('trace.ready.length>1',timeout=60000)
    page.wait_for_timeout(800)
    contact('Start',(355,753))
    contact('Move',(479,728))
    shot('drag')
    contact('Start',(479,728),(zoom,68))
    contact('End',(zoom,68),first=11)
    page.wait_for_timeout(480)
    assert 'panorama=true' in page.evaluate(DB), (page.evaluate('events'),page.evaluate(DB))
    contact('Move',(425,828))
    shot('zoom')
    contact('Cancel')
    assert ['touchstart',False,2] in page.evaluate('events')
    tap(zoom,68)
    assert 'panorama=false' in page.evaluate(DB)
    tap(1824,73)
    shot('pause')
    tap(1470,235)
    size(390,844)
    assert page.locator('#rotate').is_visible()
    shot('portrait')
    page.keyboard.press('Space')
    size(740,360)
    assert page.locator('#rotate').is_hidden()
    shot('return')
    tap(1317,375)
    assert 'muted=false' in page.evaluate(DB), 'Rotation did not pause'
    tap(1470,235)
    # Playwright keeps focus emulation enabled. First put a second real tab
    # in front, then release emulation while the game is in the background.
    before = page.evaluate('events.length')
    tab = context.new_page()
    tab.bring_to_front()
    tab.wait_for_function('document.hasFocus()')
    client.send('Emulation.setFocusEmulationEnabled',{'enabled':True})
    client.send('Emulation.setFocusEmulationEnabled',{'enabled':False})
    tab.wait_for_timeout(420)
    changes = page.evaluate('n=>events.slice(n)',before)
    data['tabBlur'] = any(e[0]=='blur' for e in changes)
    page.bring_to_front()
    tab.close()
    # Chromium under automation can keep two tabs focused. In that case
    # move focus to another document. No synthetic blur or game callback.
    if not data['tabBlur']:
        frame = page.evaluate_handle("""() => {
            const other=document.createElement('iframe');
            document.body.appendChild(other);
            other.contentWindow.focus();
            return other;
        }""")
        page.wait_for_function("document.activeElement.tagName === 'IFRAME'")
        frame.evaluate('element => element.remove()')
        page.locator('canvas').focus()
    page.wait_for_timeout(520)
    data['focusEvents'] = page.evaluate('n=>events.slice(n)',before)
    print('Focus loss', 'tab' if data['tabBlur'] else 'iframe',data['focusEvents'],flush=True)
    assert any(e[0]=='blur' for e in data['focusEvents'])
    data['nativeVisibility'] = ['visibilitychange',True,None] in page.evaluate('events')
    shot('foreground')
    tap(1317,375)
    assert 'muted=true' in page.evaluate(DB), 'Focus loss did not pause'
    tap(1470,235)
    # Playwright may force visible state even in a background tab. Separately
    # exercise the DOM listener, recording that this branch is synthetic.
    page.evaluate("""() => {
        Object.defineProperty(document,'hidden',{value:true,configurable:true});
        document.dispatchEvent(new Event('visibilitychange'));
        delete document.hidden;
        document.dispatchEvent(new Event('visibilitychange'));
    }""")
    page.wait_for_timeout(450)
    tap(1317,375)
    assert 'muted=false' in page.evaluate(DB), 'Visibility handler did not pause'
    data['syntheticVisibility'] = True
    data['events'] = page.evaluate('events')
    for width,height in [(667,375),(915,412),(1024,768),(844,390)]:
        size(width,height)
    tap(1470,910)
    tap(1470,910)
    shot('home')
    # Only the new, ephemeral browser profile receives invalid data.
    damaged = '[view]\nsize=???'
    page.evaluate(DB,damaged)
    start()
    assert page.evaluate('VoidfireWeb.preferences') is None
    tap(1576,96)
    assert page.evaluate(DB) == damaged
    shot('protected')
    page.add_init_script("""Object.defineProperty(navigator,'deviceMemory',{value:2});
        const open = IDBFactory.prototype.open;
        IDBFactory.prototype.open = function(name,...a){
            if (name==='voxel-roguelite-voidfire') throw new DOMException('Blocked','SecurityError');
            return open.call(this,name,...a);
        };""")
    start()
    assert page.evaluate('VoidfireWeb.economy') and page.locator('#notice').inner_text()
    tap(303,866)
    page.wait_for_function('trace.ready.length>1',timeout=60000)
    tap(1824,73)
    shot('blocked')
    assert not errors,errors
    data.update(settings=settings, protected=True, blocked=True,errors=errors)
    (out/'mobile.json').write_text(json.dumps(data,ensure_ascii=False,indent=2),encoding='utf-8')
    context.close()
    print('Mobile browser checks passed',flush=True)


if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('site',type=Path)
    ap.add_argument('--out',type=Path,default=Path('output/playwright/v3/mobile'))
    ap.add_argument('--zoom',type=int,default=1651)
    args=ap.parse_args()
    args.out.mkdir(parents=True,exist_ok=True)
    assert (args.site/'index.html').is_file()
    with serve(str(args.site)) as url,sync_playwright() as p:
        b=launch(p,'chrome')
        run(b,url,args.out,args.zoom)
        b.close()
