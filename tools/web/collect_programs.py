"""Capture Voidfire's exact post-transform WebGL 2 shader pairs for startup + first battle.

Runs a real local Web export in a fresh Chrome profile with pre-compilation
disabled, records the final transformed vertex/fragment GLSL (including
transform-feedback programs) submitted to WebGL 2, and writes a deduplicated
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
  window.__VF_CAPTURE = { phase: 'boot', pairs: [], tfCount: 0 };
  // Disable pre-compilation during capture so Godot compiles its natural set.
  const origFetch = window.fetch;
  window.fetch = function(input, init) {
    const url = typeof input === 'string' ? input : (input && input.url) || '';
    if (url.endsWith('.programs.gz') || url.endsWith('.encounters.gz')) {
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
      const tfProgs = new WeakMap();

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
        tfProgs.set(p, [Array.from(vars), mode]);
        return oTF(p, vars, mode);
      };
      const oLP = gl.linkProgram.bind(gl);
      gl.linkProgram = function(p) {
        const arr = pShaders.get(p) || [];
        const vs = arr.find(x => x.tag === 'v');
        const fs = arr.find(x => x.tag === 'f');
        const tf = tfProgs.get(p) || null;
        if (vs && fs && vs.src && fs.src) {
          if (tf) window.__VF_CAPTURE.tfCount++;
          window.__VF_CAPTURE.pairs.push([vs.src, fs.src, tf, window.__VF_CAPTURE.phase]);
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

def pair_key(vs, fs, tf):
    if tf:
        return (vs, fs, tuple(tf[0]), int(tf[1]))
    return (vs, fs, None, None)

def encode_catalogue(items):
    line_to_idx = {}
    lines = []
    shader_to_idx = {}
    shaders = []
    entries = []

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

    for vs, fs, tf in items:
        v_idx = intern_shader(0, vs)
        f_idx = intern_shader(1, fs)
        if tf:
            entries.append([v_idx, f_idx, list(tf[0]), int(tf[1])])
        else:
            entries.append([v_idx, f_idx])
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
    # Preserve order and per-session multiplicity (up to 2 when normalized
    # unshaded variants link twice within one browser session).
    ordered_keys = []
    key_counts = {}
    key_phase = {}
    base_counts = {}
    phase_counts = {}
    tf_count = 0
    total_links = 0

    def ingest_run(pairs):
        nonlocal total_links
        run_counts = {}
        for vs, fs, tf, ph in pairs:
            total_links += 1
            phase_counts[ph] = phase_counts.get(ph, 0) + 1
            k = pair_key(vs, fs, tf)
            run_counts[k] = run_counts.get(k, 0) + 1
            cap = 1 if tf else 4
            want = min(cap, run_counts[k])
            if k not in key_counts:
                ordered_keys.append(k)
                key_counts[k] = want
                key_phase[k] = 0 if ph == "boot" else 1
            elif want > key_counts[k]:
                key_counts[k] = want
            if ph == "boot":
                key_phase[k] = 0

    if args.extend_crowd or args.campaign_out:
        lines, shaders, programs = json.loads(gzip.decompress(out_path.read_bytes()))
        texts = ["\n".join(lines[i] for i in item[1]) for item in shaders]
        for entry in programs:
            tf = [entry[2], entry[3]] if len(entry) == 4 else None
            k = pair_key(texts[entry[0]], texts[entry[1]], tf)
            if k not in key_counts:
                ordered_keys.append(k)
                key_counts[k] = 0
                key_phase[k] = 0 if tf else 1
            key_counts[k] += 1
            base_counts[k] = key_counts[k]
        if args.campaign_out:
            if out_path == args.campaign_out.resolve():
                ap.error("Use a separate campaign catalogue file")
            out_path = args.campaign_out.resolve()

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
                    ingest_run(data["pairs"])
                    tf_count += data["tfCount"]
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
                ingest_run(data["pairs"])
                tf_count += data["tfCount"]
                print("Starter",gun,len(data["pairs"]),"links (tf=",data["tfCount"],")",flush=True)
            browser.close()
    finally:
        server.shutdown()
        server.server_close()

    # Schedule longest-processing-time-first within boot (0) then battle (1)
    # so ANGLE's worker threads start 600ms TF and heavy fragment shaders first.
    if not args.campaign_out:
        ordered_keys.sort(key=lambda k: (
            key_phase.get(k, 1),
            0 if k[2] is not None else 1,
            -(len(k[0]) + len(k[1]))
        ))
    items = []
    for k in ordered_keys:
        vs, fs, vars_t, mode = k
        tf = (list(vars_t), mode) if vars_t is not None else None
        if args.campaign_out:
            if k in base_counts:
                continue
            items.append((vs, fs, tf))
        else:
            for _ in range(key_counts[k]):
                items.append((vs, fs, tf))

    # Verify DISABLE_LIGHT_AREA was actually present on area-light shaders
    area_shaders = sum(1 for vs, fs, _ in items if "area_light_indices[" in fs or "area_light_indices[" in vs)
    disabled_area = sum(1 for vs, fs, _ in items if "#define DISABLE_LIGHT_AREA\n" in fs or "#define DISABLE_LIGHT_AREA\n" in vs)
    if area_shaders == 0 or disabled_area != area_shaders:
        raise RuntimeError(f"DISABLE_LIGHT_AREA mismatch: area={area_shaders}, disabled={disabled_area}")

    catalogue = encode_catalogue(items)
    if not catalogue[2] or len(catalogue[0])>=20000 or len(catalogue[1])>800 or len(catalogue[2])>400:
        raise RuntimeError(f"Catalogue exceeds runtime limits: lines={len(catalogue[0])}, shaders={len(catalogue[1])}, entries={len(catalogue[2])}")
    payload = json.dumps(catalogue, separators=(",", ":"), ensure_ascii=True).encode("utf8")
    compressed = gzip.compress(payload, compresslevel=9, mtime=0)
    assert gzip.decompress(compressed) == payload
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_bytes(compressed)
    tf_entries = sum(1 for e in catalogue[2] if len(e) == 4)
    print(
        f"Captured {total_links} linked programs ({len(ordered_keys)} unique, "
        f"TF entries={tf_entries}, areaDisabled={disabled_area}/{area_shaders})"
    )
    print(f"Phases: {phase_counts}")
    print(f"Catalogue: {len(catalogue[0])} unique lines, {len(catalogue[1])} unique shaders, "
          f"{len(catalogue[2])} pairs, {len(payload):,} raw bytes -> {len(compressed):,} gzip bytes -> {out_path}")

if __name__ == "__main__":
    main()
