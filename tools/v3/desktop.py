"""Exercise the desktop Web UI and measure signal inside the game's Web Audio graph."""
import argparse
import json
from pathlib import Path

from browser import instrument, launch, serve, sync_playwright
from mobile import DB


# Read the browser's existing output graph, never system audio or a microphone.
METER = """
window.meters = [];
window.displayEvents = [];
for(const event of ['fullscreenchange','fullscreenerror']) {
    document.addEventListener(event,()=>displayEvents.push([event,!!document.fullscreenElement]));
}
const fullscreen = Element.prototype.requestFullscreen;
if (fullscreen) Element.prototype.requestFullscreen = function(...args) {
    displayEvents.push(['request', document.fullscreenEnabled, navigator.userActivation?.isActive]);
    const result = fullscreen.apply(this,args);
    result.catch(e=>displayEvents.push(['rejected',e.name,e.message]));
    return result;
};
const connect = AudioNode.prototype.connect;
AudioNode.prototype.connect = function(...args) {
    const target = args[0];
    const result = connect.call(this, ...args);
    if (target instanceof AudioDestinationNode) {
        const meter = this.context.createAnalyser();
        meter.fftSize = 2048;
        connect.call(this,meter);
        meters.push(meter);
    }
    return result;
};
window.signal = ()=>meters.map(m=>{
    const data = new Float32Array(m.fftSize);
    m.getFloatTimeDomainData(data);
    return [m.context.state, Math.max(...data.map(Math.abs))];
});
"""


def run(browser, url, output, tour, no_catalogue):
    page = browser.new_page(viewport={'width':1280, 'height':720})
    errors = instrument(page)
    page.add_init_script(METER)
    if no_catalogue:
        page.add_init_script("Object.defineProperty(window,'DecompressionStream',{value:undefined})")
    page.goto(url,wait_until='domcontentloaded')
    page.wait_for_timeout(220)
    page.screenshot(path=output/'loading.png')
    page.wait_for_function('trace.ready.length>=1',timeout=150000)
    page.wait_for_timeout(750)
    data = dict(browser=browser.version,uri=url.split(':')[0],
                revision=page.locator('meta[name=revision]').get_attribute('content'))
    def click(x,y):
        rect=page.locator('canvas').bounding_box()
        page.mouse.click(rect['x']+x*rect['width']/1920,rect['y']+y*rect['height']/1080)
        page.wait_for_timeout(500)
    def snap(label):
        page.screenshot(path=output/(label+'.png'))
        print(label,flush=True)
    snap('title')
    if tour:
        page.wait_for_function("document.hasFocus()")
        click(1808,70)
        page.wait_for_timeout(900)
        data['fullscreen']=page.evaluate('!!document.fullscreenElement')
        data['displayEvents']=page.evaluate('displayEvents')
        data['notice']=page.locator('#notice').inner_text()
        if data['fullscreen']:
            page.evaluate('document.exitFullscreen()')
            page.wait_for_timeout(500)
        for index in [1,2,3,4,5,0]:
            click(498,469)
            click(229+292.5*index,550)
            page.wait_for_timeout(350)
            snap('station'+str(index))
        click(617,850)
        snap('codex')
        page.keyboard.press('Escape')
        page.wait_for_timeout(480)
    page.keyboard.press('Digit2')
    page.wait_for_timeout(450)
    page.keyboard.press('Enter')
    page.wait_for_function('trace.ready.length>=2',timeout=120000)
    for key in ('d','s','w'):
        page.keyboard.down(key)
        page.wait_for_timeout(740)
        page.keyboard.up(key)
    def levels():
        samples = []
        for _ in range(5):
            samples.extend(page.evaluate('signal()'))
            page.wait_for_timeout(60)
        active = [peak for state,peak in samples if state=='running']
        assert active, 'No running audio graph'
        return max(active)
    data['playing']=levels()
    snap('fight')
    page.keyboard.press('m')
    page.wait_for_timeout(850)
    data['muted']=levels()
    assert 'muted=true' in page.evaluate(DB)
    page.keyboard.press('m')
    page.wait_for_timeout(480)
    page.keyboard.press('Tab')
    page.wait_for_timeout(460)
    assert 'panorama=true' in page.evaluate(DB)
    page.keyboard.press('p')
    page.wait_for_timeout(430)
    snap('pause')
    data['programs']=page.evaluate('VoidfirePrograms.stats')
    data['ready']=page.evaluate('trace.ready')
    data['errors']=errors
    data['gl']=page.evaluate('trace.gl.renderer')
    (output/'desktop.json').write_text(json.dumps(data,indent=2),encoding='utf-8')
    print(data,flush=True)
    assert not errors,errors
    assert data['playing']>0.0001 and data['muted']<0.00001, 'Audio level check failed'
    assert data['programs']['submitted']==0 or data['programs']['matched']>0
    assert not data['programs']['loadFailed']
    if tour:
        assert data['fullscreen'] or '全屏' in data['notice'], data['displayEvents']
    if no_catalogue:
        assert data['programs']['submitted']==0
    page.context.close()


if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('site')
    ap.add_argument('--browser',choices=['chrome','chromium','msedge','firefox'],default='chrome')
    ap.add_argument('--tour',action='store_true')
    ap.add_argument('--no-catalogue',action='store_true')
    ap.add_argument('--out',type=Path)
    opt=ap.parse_args()
    out=opt.out or Path('output/playwright/v3')/opt.browser
    out.mkdir(parents=True,exist_ok=True)
    with serve(opt.site) as url,sync_playwright() as p:
        b=launch(p,opt.browser)
        run(b,url,out,opt.tour,opt.no_catalogue)
        b.close()
