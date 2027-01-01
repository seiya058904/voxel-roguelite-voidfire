// Optional WebGL 2 parallel shader pre-compilation for Voidfire's first battle.
// Always applies the canvas DISABLE_LIGHT_AREA specialization on every path.
// Only pre-links exact transformed vertex/fragment pairs on the real WebGL 2
// context when KHR_parallel_shader_compile is available. Never fakes compile or
// link status; any missing catalogue, unsupported extension, transform-feedback
// program, source mismatch, or context loss falls back to Godot's normal path.
const VoidfirePrograms = (() => {
  const sources = new WeakMap();
  const isVertex = new WeakMap();
  const deferred = new WeakSet();
  const pairs = new WeakMap();
  // Nested Map<vsText, Map<fsText, WebGLProgram[]>> avoids giant string concats
  // while keeping exact byte-for-byte vertex + fragment source equality.
  const ready = new Map();
  const preVert = new Map();
  const preFrag = new Map();
  const vertUses = new Map();
  const fragUses = new Map();
  const stats = {
    active: false,
    submitted: 0,
    matched: 0,
    missed: 0,
    fallbackCompiles: 0,
    loadFailed: false,
  };
  let catalogue = null;
  let closed = false;
  let combat = null;
  // The first 248 entries cover all three first-wave loadouts.
  const starters = 248;
  let context = null;

  function normalize(source) {
    if (
      typeof source === 'string' &&
      source.includes('uniform uint area_light_indices[') &&
      !source.includes('#define DISABLE_LIGHT_AREA\n')
    ) {
      return source.replace('#version 300 es\n', '#version 300 es\n#define DISABLE_LIGHT_AREA\n');
    }
    return source;
  }

  function validCatalogue(data) {
    if (!Array.isArray(data) || data.length !== 3) return false;
    const [lines, shaders, entries] = data;
    if (!Array.isArray(lines) || lines.length === 0 || lines.length >= 16000) return false;
    if (!Array.isArray(shaders) || shaders.length === 0 || shaders.length > 640) return false;
    if (!Array.isArray(entries) || entries.length === 0 || entries.length > 320) return false;
    for (const item of shaders) {
      if (!Array.isArray(item) || item.length !== 2) return false;
      const [stage, seq] = item;
      if ((stage !== 0 && stage !== 1) || !Array.isArray(seq) || seq.length === 0) return false;
      for (const idx of seq) {
        if (!Number.isInteger(idx) || idx < 0 || idx >= lines.length) return false;
      }
    }
    for (const entry of entries) {
      if (!Array.isArray(entry) || entry.length !== 2) return false;
      const [vsIdx, fsIdx] = entry;
      if (
        !Number.isInteger(vsIdx) || vsIdx < 0 || vsIdx >= shaders.length || shaders[vsIdx][0] !== 0 ||
        !Number.isInteger(fsIdx) || fsIdx < 0 || fsIdx >= shaders.length || shaders[fsIdx][0] !== 1
      ) {
        return false;
      }
    }
    return true;
  }

  async function download(url) {
    if (!url || typeof DecompressionStream !== 'function') return;
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), 6000);
    try {
      const response = await fetch(url, { signal: controller.signal });
      if (!response.ok || !response.body) {
        stats.loadFailed = true;
        return;
      }
      const data = await new Response(
        response.body.pipeThrough(new DecompressionStream('gzip'))
      ).json();
      if (validCatalogue(data)) return data;
      stats.loadFailed = true;
    } catch {
      stats.loadFailed = true;
    } finally {
      clearTimeout(timer);
    }
  }

  async function load(url) {
    const data = await download(url);
    if (!closed && data) catalogue = data;
  }

  function reset() {
    ready.clear();
    preVert.clear();
    preFrag.clear();
    vertUses.clear();
    fragUses.clear();
    context = null;
    combat = null;
    stats.active = false;
  }

  function buildSource(lines, seq) {
    const out = new Array(seq.length);
    for (let i = 0; i < seq.length; i++) out[i] = lines[seq[i]];
    return out.join('\n');
  }

  // Mirror the pinned 4.8 WebGL 2 attributes on the *same* canvas.
  // Submit while the pack, filesystem and Wasm are still being prepared.
  function prime(canvas) {
    closed = true;
    if (!catalogue) return;
    const gl = canvas.getContext('webgl2', {
      alpha: false, depth: true, stencil: false, antialias: false,
      premultipliedAlpha: true, preserveDrawingBuffer: true,
      powerPreference: 'default', failIfMajorPerformanceCaveat: false, desynchronized: false,
    });
    submit(gl);
  }

  function afterTitle() {
    if (!combat || !context || context.isContextLost()) return;
    // Spread the optional tail over real frames. A single large submission
    // can block the next status query when Enter follows the title promptly.
    const [lines, shaders, entries] = combat;
    catalogue = [lines, shaders, entries.splice(0, 1)];
    if (!entries.length) combat = null;
    submit(context);
    if (combat) requestAnimationFrame(afterTitle);
  }

  function submit(gl) {
    if (!catalogue) return;
    const [lines, shaders, entries] = catalogue;
    catalogue = null;
    if (!gl || gl.isContextLost() || !gl.getExtension('KHR_parallel_shader_compile')) return;
    // The catalogue is ordered by first use. Leave the tail for the title
    // frame so the compiler can finish the menu before the heavy battle set.
    // Exact source matching remains authoritative on other browsers.
    if (!context && entries.length > starters) combat = [lines, shaders, entries.splice(starters)];
    const required = new Set(entries.flat());
    context = gl;
    stats.active = true;
    const texts = new Array(shaders.length);
    const objs = new Array(shaders.length);
    let program = null;
    try {
      for (let i = 0; i < shaders.length; i++) {
        if (!required.has(i)) continue;
        const stage = shaders[i][0];
        const text = buildSource(lines, shaders[i][1]);
        const pool = stage === 0 ? preVert : preFrag;
        texts[i] = text;
        if (pool.has(text)) {
          objs[i] = pool.get(text);
          continue;
        }
        const shader = gl.createShader(stage === 0 ? gl.VERTEX_SHADER : gl.FRAGMENT_SHADER);
        if (!shader) throw new Error('Shader allocation failed');
        gl.shaderSource(shader, text);
        gl.compileShader(shader);
        objs[i] = shader;
        pool.set(text, shader);
      }
      for (const entry of entries) {
        const vsIdx = entry[0];
        const fsIdx = entry[1];
        const vsText = texts[vsIdx];
        const fsText = texts[fsIdx];
        program = gl.createProgram();
        if (!program) break;
        gl.attachShader(program, objs[vsIdx]);
        gl.attachShader(program, objs[fsIdx]);
        gl.linkProgram(program);

        let byFs = ready.get(vsText);
        if (!byFs) {
          byFs = new Map();
          ready.set(vsText, byFs);
        }
        let bucket = byFs.get(fsText);
        if (!bucket) {
          bucket = [];
          byFs.set(fsText, bucket);
        }
        bucket.push(program);
        program = null;
        vertUses.set(vsText, (vertUses.get(vsText) || 0) + 1);
        fragUses.set(fsText, (fragUses.get(fsText) || 0) + 1);
        stats.submitted++;
      }
    } catch {
      if (program && !gl.isContextLost()) gl.deleteProgram(program);
    }
    if (!ready.size) {
      for (const s of preVert.values()) {
        if (!gl.isContextLost()) gl.deleteShader(s);
      }
      for (const s of preFrag.values()) {
        if (!gl.isContextLost()) gl.deleteShader(s);
      }
      reset();
      return;
    }
    gl.flush();
    if (gl.canvas) {
      gl.canvas.addEventListener('webglcontextlost', reset, { once: true });
    }
  }

  // Once the opening wave has rendered, release prelinked variants for
  // unused starting gear. The engine owns every consumed program.
  function retire() {
    closed = true;
    catalogue = null;
    if (!context || context.isContextLost()) return;
    for (const variants of ready.values()) {
      for (const bucket of variants.values()) {
        for (const unused of bucket) context.deleteProgram(unused);
      }
    }
    for (const pool of [preVert, preFrag]) {
      for (const shader of pool.values()) context.deleteShader(shader);
    }
    stats.retired = stats.submitted - stats.matched;
    reset();
  }

  // Discard unused starter programs first. Later encounters are a separate
  // download, so a slow connection never delays the title or battle entry.
  async function encounters(url) {
    const gl = context;
    retire();
    if (!gl || gl.isContextLost() || !url) return;
    const data = await download(url);
    if (!data || gl.isContextLost()) return;
    const [lines, shaders, entries] = data;
    function step() {
      if (gl.isContextLost() || !entries.length) return;
      catalogue = [lines, shaders, entries.splice(0, 1)];
      submit(gl);
      if (context && entries.length) setTimeout(() => requestAnimationFrame(step), 65);
    }
    requestAnimationFrame(step);
    setTimeout(() => { entries.length = 0; retire(); }, 600000);
  }

  function createShader(gl, type) {
    const shader = gl.createShader(type);
    if (shader && (catalogue || ready.size)) {
      isVertex.set(shader, type === gl.VERTEX_SHADER);
    }
    return shader;
  }

  function shaderSource(gl, shader, source) {
    const text = normalize(source);
    if (catalogue || ready.size) sources.set(shader, text);
    gl.shaderSource(shader, text);
  }

  function compile(gl, shader) {
    if (gl === context && !gl.isContextLost() && ready.size) {
      const text = sources.get(shader);
      if (text !== undefined) {
        const pool = isVertex.get(shader) ? preVert : preFrag;
        if (pool.has(text)) {
          deferred.add(shader);
          return;
        }
      }
    }
    gl.compileShader(shader);
  }

  function shaderParam(gl, shader, pname) {
    if (deferred.has(shader)) {
      if (gl === context && !gl.isContextLost() && pname === gl.COMPILE_STATUS) {
        const text = sources.get(shader);
        const pool = isVertex.get(shader) ? preVert : preFrag;
        const pre = text !== undefined ? pool.get(text) : null;
        if (pre && gl.getShaderParameter(pre, gl.COMPILE_STATUS)) return true;
      }
      deferred.delete(shader);
      stats.fallbackCompiles++;
      gl.compileShader(shader);
    }
    return gl.getShaderParameter(shader, pname);
  }

  function attach(program, shader) {
    if (!ready.size) return;
    let list = pairs.get(program);
    if (!list) {
      list = [];
      pairs.set(program, list);
    }
    list.push({ shader, vert: !!isVertex.get(shader), text: sources.get(shader) });
  }

  function flushDeferred(gl, pair) {
    if (!pair) return;
    for (const item of pair) {
      sources.delete(item.shader);
      if (deferred.has(item.shader)) {
        deferred.delete(item.shader);
        stats.fallbackCompiles++;
        gl.compileShader(item.shader);
      }
    }
  }

  function skip(gl, program) {
    flushDeferred(gl, pairs.get(program));
    pairs.delete(program);
  }

  function releaseShader(gl, text, vert) {
    const uses = vert ? vertUses : fragUses;
    const pool = vert ? preVert : preFrag;
    const left = (uses.get(text) || 0) - 1;
    if (left > 0) {
      uses.set(text, left);
      return;
    }
    uses.delete(text);
    const shader = pool.get(text);
    if (shader) {
      pool.delete(text);
      if (!gl.isContextLost()) gl.deleteShader(shader);
    }
  }

  function link(gl, program, handles) {
    const pair = pairs.get(program);
    pairs.delete(program);
    if (gl === context && !gl.isContextLost() && pair && pair.length === 2) {
      const vs = pair[0].vert ? pair[0] : pair[1].vert ? pair[1] : null;
      const fs = !pair[0].vert ? pair[0] : !pair[1].vert ? pair[1] : null;
      if (vs && fs && vs.text && fs.text) {
        const byFs = ready.get(vs.text);
        const bucket = byFs ? byFs.get(fs.text) : null;
        if (bucket && bucket.length) {
          const compiled = bucket.pop();
          if (!bucket.length) {
            byFs.delete(fs.text);
            if (!byFs.size) ready.delete(vs.text);
          }
          sources.delete(vs.shader);
          sources.delete(fs.shader);
          deferred.delete(vs.shader);
          deferred.delete(fs.shader);
          releaseShader(gl, vs.text, true);
          releaseShader(gl, fs.text, false);
          // Preserve Emscripten handle bookkeeping; Godot still checks real
          // LINK_STATUS and binds every uniform on the linked program.
          Object.assign(compiled, program);
          handles[program.name] = compiled;
          gl.deleteProgram(program);
          stats.matched++;
          return compiled;
        }
      }
    }
    flushDeferred(gl, pair);
    if (stats.active) stats.missed++;
    gl.linkProgram(program);
    return program;
  }

  return {
    load,
    submit,
    prime,
    afterTitle,
    encounters,
    createShader,
    shaderSource,
    compile,
    shaderParam,
    attach,
    skip,
    link,
    normalize,
    stats,
  };
})();
window.VoidfirePrograms = VoidfirePrograms;
