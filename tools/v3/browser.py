"""Exercise an unmodified Web export using a local browser. Python Playwright, as in collect_programs.py."""
import argparse
import contextlib
import json
import math
import os
import re
import threading
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from playwright.sync_api import sync_playwright

INIT = r"""
window.trace = {frames: [], start: performance.now(), ready: [], paint: [], gl: {}};
const wrap = HTMLCanvasElement.prototype.getContext;
HTMLCanvasElement.prototype.getContext = function(type, ...args) {
    const ctx = wrap.call(this, type, ...args);
    if (this.id === 'canvas' && ctx && type === 'webgl2' && !trace.gl.renderer) {
        const ext = ctx.getExtension('WEBGL_debug_renderer_info');
        trace.gl = {ms: performance.now(), renderer: ctx.getParameter(ext ? ext.UNMASKED_RENDERER_WEBGL : ctx.RENDERER),
                    attrs: ctx.getContextAttributes(), options: args[0]};
        this.addEventListener('webglcontextlost', () => {trace.lost = true; console.error('GRAPHICS DEVICE LOST');});
    }
    return ctx;
};
addEventListener('DOMContentLoaded', () => {
    const loading = document.getElementById('loading');
    new MutationObserver(() => {
        if (loading.hidden) {
            trace.ready.push(performance.now());
            // Observe the first animation callback after a render opportunity.
            requestAnimationFrame(() => requestAnimationFrame(() => trace.paint.push(performance.now())));
        }
    }).observe(loading, {attributes: true, attributeFilter: ['hidden']});
});
addEventListener('keydown', e => { if (e.code === 'Enter') trace.enter = performance.now(); }, true);
function frame(t) {
    trace.frames.push(t);
    requestAnimationFrame(frame);
}
requestAnimationFrame(frame);
"""

class Quiet(SimpleHTTPRequestHandler):
    def log_message(self, *_args):
        pass


@contextlib.contextmanager
def serve(site):
    if site.startswith('https://'):
        yield site
        return
    server = ThreadingHTTPServer(('127.0.0.1', 0), partial(Quiet, directory=str(Path(site).resolve())))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    try:
        yield 'http://127.0.0.1:%s/' % server.server_port
    finally:
        server.shutdown()
        server.server_close()


def metrics(data):
    start, fight = data['ready'][:2]
    ts = [t for t in data['frames'] if fight <= t < fight + 6000]
    gaps = sorted(b-a for a, b in zip(ts, ts[1:]))
    if len(gaps) < 2:
        raise ValueError('No active fight frames')
    return dict(title=round(start), transition=round(fight-data['enter']), frames=len(gaps),
                title_callback=round(data['paint'][0]), battle_callback=round(data['paint'][1]-data['enter']),
                p95=round(gaps[math.ceil(0.95*len(gaps))-1], 2),
                p99=round(gaps[math.ceil(0.99*len(gaps))-1], 2), worst=round(max(gaps), 2),
                over50=sum(v>50 for v in gaps), over100=sum(v>100 for v in gaps))


def instrument(page):
    errors = []
    page.add_init_script(INIT)
    def report(msg):
        errors.append(msg)
        print('browser error:', msg[:550], flush=True)
        if re.search('context lost|device lost|device_removed|gpu crash', msg, re.I):
            page.context.close()
            raise RuntimeError('Graphics failure. Stop this test series.')
    page.on('pageerror', lambda e: report(str(e)))
    page.on('console', lambda m: report(m.text) if m.type=='error' and 'favicon.ico' not in m.text else None)
    page.on('crash', lambda *_: report('GPU crash or page process failure'))
    return errors


def measure(browser, url, output, warm):
    context = browser.new_context(viewport={'width':1280, 'height':720})
    page = context.new_page()
    errors = instrument(page)
    for cycle in range(2 if warm else 1):
        page.goto(url, wait_until='domcontentloaded', timeout=90000)
        page.wait_for_function('trace.ready.length >= 1', timeout=120000)
        page.wait_for_timeout(1200)
        page.keyboard.press('Enter')
        page.wait_for_function('trace.ready.length >= 2', timeout=90000)
        for key in ('d','s','a','w','d','w'):
            page.keyboard.down(key)
            page.wait_for_timeout(1000)
            page.keyboard.up(key)
        data = page.evaluate("""() => ({...trace, programs: window.VoidfirePrograms?.stats,
            heap: performance.memory?.usedJSHeapSize, version: document.querySelector('meta[name=revision]').content,
            downloads: performance.getEntriesByType('resource').map(r=>[r.name.split('/').pop(),r.encodedBodySize,r.responseEnd])})""")
        data['browser'] = browser.version
        data['visible'] = os.getenv('VOIDFIRE_VISIBLE') == '1'
        data['errors'] = list(errors)
        data['metrics'] = metrics(data)
        suffix = '-warm' if cycle else '-cold'
        output.with_name(output.name+suffix+'.json').write_text(json.dumps(data, separators=(',',':')),encoding='utf-8')
        print(output.name+suffix, data['metrics'], data['programs'], data['gl'].get('renderer'), flush=True)
        if errors or data.get('lost'):
            raise RuntimeError('Browser reported an error')
    context.close()


def launch(p, browser):
    # Keep routine QA off the user's desktop. Visible performance captures
    # are an explicit opt-in and must not be mixed with headless samples.
    headless = os.getenv('VOIDFIRE_VISIBLE') != '1'
    if browser == 'chromium':
        return p.chromium.launch(executable_path=os.getenv('PLAYWRIGHT_CHROMIUM'),headless=headless)
    if browser == 'firefox':
        return p.firefox.launch(executable_path=os.getenv('PLAYWRIGHT_FIREFOX'),headless=headless)
    return p.chromium.launch(channel=browser, headless=headless)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('site')
    parser.add_argument('name')
    parser.add_argument('--browser', choices=['firefox','chrome','chromium','msedge'], default='chrome')
    parser.add_argument('--warm', action='store_true')
    parser.add_argument('--output', type=Path, default=Path('output/playwright/v3'))
    args = parser.parse_args()
    args.output.mkdir(exist_ok=True, parents=True)
    with serve(args.site) as url, sync_playwright() as p:
        browser = launch(p,args.browser)
        measure(browser,url,args.output / args.name,args.warm)
        browser.close()


if __name__ == '__main__':
    main()
