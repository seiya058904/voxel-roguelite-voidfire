"""Capture Voidfire's exact post-transform WebGL 2 shader pairs for startup + first battle.

Runs a real local Web export in a fresh Chrome profile with pre-compilation
disabled, records the final transformed vertex/fragment GLSL submitted to
WebGL 2 (excluding transform-feedback programs), and writes a deduplicated
gzipped catalogue for optional KHR_parallel_shader_compile pre-linking.
"""
import argparse
import gzip
import json
import shutil
import tempfile
import threading
import time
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
    args = ap.parse_args()

    site_dir = Path(args.site).resolve()
    out_path = Path(args.out).resolve()
    handler = partial(QuietHandler, directory=str(site_dir))
    server = ThreadingHTTPServer(("127.0.0.1", 0), handler)
    url = f"http://127.0.0.1:{server.server_address[1]}/index.html"
    threading.Thread(target=server.serve_forever, daemon=True).start()

    profile_dir = tempfile.mkdtemp(prefix="vf-collect-")
    try:
        with sync_playwright() as p:
            ctx = p.chromium.launch_persistent_context(
                profile_dir,
                channel="chrome",
                headless=False,
                viewport={"width": 1280, "height": 720},
                args=["--disable-background-timer-throttling", "--disable-renderer-backgrounding"],
            )
            page = ctx.pages[0] if ctx.pages else ctx.new_page()
            errors = []
            page.on("pageerror", lambda e: errors.append(str(e)))
            page.on("console", lambda m: errors.append(m.text) if m.type == "error" else None)
            page.add_init_script(RECORDER_JS)

            page.goto(url, wait_until="domcontentloaded", timeout=60000)
            page.wait_for_function("() => document.getElementById('loading').hidden === true", timeout=90000)
            time.sleep(0.6)

            if args.all_starters:
                # Cycle starting guns 2 & 3 on the title screen, then return to gun 1
                page.evaluate("() => { window.__VF_CAPTURE.phase = 'starters_menu'; }")
                for key in ("Digit2", "Digit3", "Digit1"):
                    page.keyboard.press(key)
                    time.sleep(0.4)

            # Enter first battle with default starting gun
            page.evaluate("() => { window.__VF_CAPTURE.phase = 'start_battle'; }")
            page.keyboard.press("Enter")
            time.sleep(0.2)
            page.wait_for_function("() => document.getElementById('loading').hidden === true", timeout=90000)

            page.evaluate("() => { window.__VF_CAPTURE.phase = 'combat'; }")
            # Active first-battle combat window: spawns, firing, hits, omni light, pickups, warnings
            for key in ("KeyD", "KeyS", "KeyA", "KeyW", "KeyD", "KeyW"):
                page.keyboard.down(key)
                time.sleep(1.0)
                page.keyboard.up(key)

            data = page.evaluate("() => window.__VF_CAPTURE")
            ctx.close()
    finally:
        server.shutdown()
        shutil.rmtree(profile_dir, ignore_errors=True)

    if errors:
        raise RuntimeError(f"Capture encountered browser errors: {errors}")

    raw_pairs = data["pairs"]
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

    catalogue = encode_catalogue(unique_pairs)
    payload = json.dumps(catalogue, separators=(",", ":"), ensure_ascii=True).encode("utf8")
    compressed = gzip.compress(payload, compresslevel=9, mtime=0)
    assert gzip.decompress(compressed) == payload
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_bytes(compressed)
    print(
        f"Captured {len(raw_pairs)} linked programs ({len(unique_pairs)} unique, "
        f"skipped TF={data['skippedTf']}, areaDisabled={disabled_area}/{area_shaders})"
    )
    print(f"Phases: {phase_counts}")
    print(f"Catalogue: {len(catalogue[0])} unique lines, {len(catalogue[1])} unique shaders, "
          f"{len(catalogue[2])} pairs, {len(payload):,} raw bytes -> {len(compressed):,} gzip bytes -> {out_path}")

if __name__ == "__main__":
    main()
