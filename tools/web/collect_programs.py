"""Capture Voidfire's exact post-transform WebGL 2 shader pairs for startup + first battle.

Runs a real local Web export in a fresh Chrome profile with pre-compilation
disabled, records the final transformed vertex/fragment GLSL submitted to
WebGL 2 (excluding transform-feedback programs), and writes a deduplicated
gzipped catalogue for optional KHR_parallel_shader_compile pre-linking.
"""
import argparse
import gzip
import json
import os
import threading
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from playwright.sync_api import sync_playwright

RECORDER_JS = r"""
(() => {
  window.__VF_CAPTURE = { phase: 'boot', pairs: [], skippedTf: 0 };
  // Disable pre-compilation during capture so Godot compiles its natural set.
  const origFetch = window.fetch;
  window.fetch = function(input, init) {
    const url = typeof input === 'string' ? input : (input && input.url) || '';
    if (url.endsWith('.programs.gz')) {
      return Promise.resolve(new Response('', { status: 404 }));
    }
    return origFetch.call(this, input, init);
  };

  const origGetContext = HTMLCanvasElement.prototype.getContext;
  HTMLCanvasElement.prototype.getContext = function(type, options) {
    const gl = origGetContext.call(this, type, options);
    if (gl && type === 'webgl2' && !gl.__vfCaptureWrapped) {
      gl.__vfCaptureWrapped = true;
      if (this.id === 'canvas') {
        this.addEventListener('webglcontextlost', () => console.error('GRAPHICS DEVICE LOST'));
      }
      const sSrc = new WeakMap();
      const sType = new WeakMap();
      const pShaders = new WeakMap();
      const tfProgs = new WeakSet();

      const oCS = gl.createShader.bind(gl);
      gl.createShader = function(t) {
        const s = oCS(t);
        if (s) sType.set(s, t === gl.VERTEX_SHADER ? 'v' : 'f');
        return s;
      };
      const oCP = gl.createProgram.bind(gl);
      gl.createProgram = function() {
        const p = oCP();
        if (p) pShaders.set(p, []);
        return p;
      };
      const oSS = gl.shaderSource.bind(gl);
      gl.shaderSource = function(s, src) {
        sSrc.set(s, src);
        return oSS(s, src);
      };
      const oAS = gl.attachShader.bind(gl);
      gl.attachShader = function(p, s) {
        const arr = pShaders.get(p);
        if (arr) arr.push({ tag: sType.get(s), src: sSrc.get(s) || '' });
        return oAS(p, s);
      };
      const oTF = gl.transformFeedbackVaryings.bind(gl);
      gl.transformFeedbackVaryings = function(p, vars, mode) {
        tfProgs.add(p);
        return oTF(p, vars, mode);
      };
      const oLP = gl.linkProgram.bind(gl);
      gl.linkProgram = function(p) {
        if (tfProgs.has(p)) {
          window.__VF_CAPTURE.skippedTf++;
        } else {
          const arr = pShaders.get(p) || [];
          const vs = arr.find(x => x.tag === 'v');
          const fs = arr.find(x => x.tag === 'f');
          if (vs && fs && vs.src && fs.src) {
            window.__VF_CAPTURE.pairs.push([vs.src, fs.src, window.__VF_CAPTURE.phase]);
          }
        }
        return oLP(p);
      };
    }
    return gl;
  };
})();
"""

class QuietHandler(SimpleHTTPRequestHandler):
    def log_message(self, format, *args):
        pass
    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

def encode_catalogue(pairs):
    line_to_idx = {}
    lines = []
    shader_to_idx = {}
    shaders = []
    entries = []
    seen = set()

    def intern_shader(stage, src):
        key = (stage, src)
        idx = shader_to_idx.get(key)
        if idx is not None:
            return idx
        seq = []
        for line in src.split("\n"):
            lidx = line_to_idx.get(line)
            if lidx is None:
                lidx = len(lines)
                line_to_idx[line] = lidx
                lines.append(line)
            seq.append(lidx)
        idx = len(shaders)
        shader_to_idx[key] = idx
        shaders.append([stage, seq])
        return idx

    for vs, fs in pairs:
        key = vs + "\0" + fs
        if key in seen:
            continue
        seen.add(key)
        entries.append([intern_shader(0, vs), intern_shader(1, fs)])
    return [lines, shaders, entries]

def main():
    root = Path(__file__).resolve().parents[2]
    ap = argparse.ArgumentParser()
    ap.add_argument("--site", default=str(root / "build/web"))
    ap.add_argument("--out", default=str(root / "tools/web/first_battle_programs.json.gz"))
    ap.add_argument("--all-starters", action="store_true",
                    help="Also exercise starting guns 2 & 3 on title + first wave")
    ap.add_argument("--extend-crowd", action="store_true",
                    help="Append six-gun pressure variants to an existing, fresh starter catalogue")
    ap.add_argument("--campaign-out", type=Path,
                    help="Write only additional campaign shader pairs missing from --out")
    args = ap.parse_args()
    if sum((bool(args.campaign_out),args.extend_crowd,args.all_starters))>1:
        ap.error("Collect starters, pressure and campaign in separate passes")

    site_dir = Path(args.site).resolve()
    out_path = Path(args.out).resolve()
    handler = partial(QuietHandler, directory=str(site_dir))
    server = ThreadingHTTPServer(("127.0.0.1", 0), handler)
    url = f"http://127.0.0.1:{server.server_address[1]}/index.html"
    threading.Thread(target=server.serve_forever, daemon=True).start()

    errors = []
    raw_pairs = []
    skipped_tf = 0
    initial = 0
    if args.extend_crowd or args.campaign_out:
        lines, shaders, programs = json.loads(gzip.decompress(out_path.read_bytes()))
        texts = ["\n".join(lines[i] for i in item[1]) for item in shaders]
        raw_pairs = [(texts[v],texts[f],"starters") for v,f in programs]
        if args.campaign_out:
            if out_path == args.campaign_out.resolve():
                ap.error("Use a separate campaign catalogue file")
            out_path = args.campaign_out.resolve()
            initial = len(raw_pairs)
    try:
        with sync_playwright() as p:
            browser = p.chromium.launch(channel="chrome", headless=os.getenv("VOIDFIRE_VISIBLE") != "1")
            for gun in ([0] if args.extend_crowd or args.campaign_out else range(1, 4 if args.all_starters else 2)):
                if args.campaign_out:
                    page = browser.new_page(viewport={"width":844,"height":390},has_touch=True,
                                            is_mobile=True,device_scale_factor=2)
                else:
                    page = browser.new_page(viewport={"width": 1280, "height": 720})
                completed = []
                def record(msg):
                    if msg.text.startswith("REPLAY "):
                        completed.append(json.loads(msg.text[7:]))
                def report(msg):
                    errors.append(msg)
                    if 'DEVICE LOST' in msg or 'context lost' in msg.lower():
                        page.context.close()
                        raise RuntimeError("Device lost. Stop collecting.")
                page.on("pageerror", lambda e: report(str(e)))
                page.on("console", lambda m: report(m.text) if m.type == "error" else None)
                if args.campaign_out:
                    page.on("console",record)
                page.add_init_script(RECORDER_JS)
                if gun == 0:
                    body = (site_dir / "index.html").read_text(encoding="utf-8")
                    flag = "--fast" if args.campaign_out else "--crowd=120"
                    body = body.replace("const engine = new Engine(",
                                        f"config.args=['--','--replay','{flag}']; const engine = new Engine(")
                    page.route(url,lambda r:r.fulfill(status=200,body=body,content_type="text/html; charset=UTF-8"))
                page.goto(url, wait_until="domcontentloaded", timeout=60000)
                loaded = "() => document.getElementById('loading').hidden === true"
                page.wait_for_function(loaded, timeout=90000)
                page.wait_for_timeout(600)
                if gun == 0:
                    if args.campaign_out:
                        page.evaluate("window.__VF_CAPTURE.phase = 'campaign'")
                        page.touchscreen.tap(413,180)
                    else:
                        page.evaluate("window.__VF_CAPTURE.phase = 'crowd'")
                        page.keyboard.press("Shift")
                    page.wait_for_function("document.getElementById('status').textContent.includes('已结束')",
                                           timeout=450000 if args.campaign_out else 180000)
                    data = page.evaluate("window.__VF_CAPTURE")
                    page.context.close()
                    if errors:
                        raise RuntimeError(errors)
                    if args.campaign_out and (not completed or completed[0]["phase"]!="CLEARED" or
                                              completed[0]["boss_phases"]!=[0,1,2]):
                        raise RuntimeError("Incomplete campaign")
                    raw_pairs.extend(data["pairs"])
                    skipped_tf += data["skippedTf"]
                    continue
                if gun > 1:
                    page.evaluate("window.__VF_CAPTURE.phase = 'starters_menu'")
                    page.keyboard.press("Digit"+str(gun))
                    page.wait_for_timeout(400)
                page.evaluate("window.__VF_CAPTURE.phase = 'start_battle'")
                page.keyboard.press("Enter")
                page.wait_for_timeout(200)
                page.wait_for_function(loaded, timeout=90000)
                page.evaluate("window.__VF_CAPTURE.phase = 'combat'")
                for key in ("KeyD", "KeyS", "KeyA", "KeyW", "KeyD", "KeyW"):
                    page.keyboard.down(key)
                    page.wait_for_timeout(1000)
                    page.keyboard.up(key)
                data = page.evaluate("window.__VF_CAPTURE")
                page.context.close()
                if errors:
                    raise RuntimeError(f"Capture encountered browser errors: {errors}")
                raw_pairs.extend(data["pairs"])
                skipped_tf += data["skippedTf"]
                print("Starter",gun,len(data["pairs"]),"links",flush=True)
            browser.close()
    finally:
        server.shutdown()
        server.server_close()

    phase_counts = {}
    unique_pairs = []
    seen = set()
    for vs, fs, ph in raw_pairs:
        phase_counts[ph] = phase_counts.get(ph, 0) + 1
        k = vs + "\0" + fs
        if k not in seen:
            seen.add(k)
            unique_pairs.append((vs, fs))

    # Verify DISABLE_LIGHT_AREA was actually present on area-light shaders
    area_shaders = sum(1 for vs, fs in unique_pairs if "area_light_indices[" in fs or "area_light_indices[" in vs)
    disabled_area = sum(1 for vs, fs in unique_pairs if "#define DISABLE_LIGHT_AREA\n" in fs or "#define DISABLE_LIGHT_AREA\n" in vs)
    if area_shaders == 0 or disabled_area != area_shaders:
        raise RuntimeError(f"DISABLE_LIGHT_AREA mismatch: area={area_shaders}, disabled={disabled_area}")

    catalogue = encode_catalogue(unique_pairs[initial:])
    if not catalogue[2] or len(catalogue[0])>=16000 or len(catalogue[1])>640 or len(catalogue[2])>320:
        raise RuntimeError("Catalogue exceeds runtime limits")
    payload = json.dumps(catalogue, separators=(",", ":"), ensure_ascii=True).encode("utf8")
    compressed = gzip.compress(payload, compresslevel=9, mtime=0)
    assert gzip.decompress(compressed) == payload
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_bytes(compressed)
    print(
        f"Captured {len(raw_pairs)} linked programs ({len(unique_pairs)} unique, "
        f"skipped TF={skipped_tf}, areaDisabled={disabled_area}/{area_shaders})"
    )
    print(f"Phases: {phase_counts}")
    print(f"Catalogue: {len(catalogue[0])} unique lines, {len(catalogue[1])} unique shaders, "
          f"{len(catalogue[2])} pairs, {len(payload):,} raw bytes -> {len(compressed):,} gzip bytes -> {out_path}")

if __name__ == "__main__":
    main()
