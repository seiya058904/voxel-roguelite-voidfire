// Optional WebGL 2 parallel shader pre-compilation for Voidfire's first battle.
// Always normalizes scene shaders (DISABLE_LIGHT_AREA and canonical unshaded
// light flags) on every browser path, including without a catalogue.
// Pre-links exact transformed vertex/fragment pairs (including transform
// feedback programs) on the real WebGL 2 context when KHR_parallel_shader_compile
// is available. Never fakes compile or link status; any missing catalogue,
// unsupported extension, source mismatch, or context loss falls back cleanly.
const VoidfirePrograms = (() => {
  const sources = new WeakMap();
  const isVertex = new WeakMap();
  const deferred = new WeakSet();
  const pairs = new WeakMap();
  const tfInfo = new WeakMap();
  // Nested Map<vsText, Map<fsKey, WebGLProgram[]>> avoids giant string concats
  // while keeping exact byte-for-byte vertex + fragment (+ TF) equality.
  const ready = new Map();
  const preVert = new Map();
  const preFrag = new Map();
  const vertUses = new Map();
  const fragUses = new Map();
  const UNSHADED_FLAGS = [
    '#define DISABLE_LIGHT_DIRECTIONAL\n',
    '#define DISABLE_LIGHT_OMNI\n',
    '#define DISABLE_LIGHT_SPOT\n',
    '#define DISABLE_LIGHTMAP\n',
    '#define DISABLE_REFLECTION_PROBE\n',
  ];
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
  let context = null;
  let listening = false;
  let retireTimer = null;
  let encountersStarted = false;

  function normalize(source) {
    if (typeof source !== 'string' || !source.includes('uniform uint area_light_indices[')) {
      return source;
    }
    let out = source;
    let inject = '';
    if (!out.includes('#define DISABLE_LIGHT_AREA\n')) {
      inject += '#define DISABLE_LIGHT_AREA\n';
    }
    if (out.includes('#define MODE_UNSHADED\n')) {
      for (const flag of UNSHADED_FLAGS) {
        if (out.includes(flag)) out = out.replace(flag, '');
        inject += flag;
      }
    }
    return inject ? out.replace('#version 300 es\n', '#version 300 es\n' + inject) : out;
  }

  function tfKey(varyings, mode) {
    return mode + ':' + Array.from(varyings).join(',');
  }

  function validCatalogue(data) {
    if (!Array.isArray(data) || data.length !== 3) return false;
    const [lines, shaders, entries] = data;
    if (!Array.isArray(lines) || lines.length === 0 || lines.length >= 20000) return false;
    if (!Array.isArray(shaders) || shaders.length === 0 || shaders.length > 800) return false;
    if (!Array.isArray(entries) || entries.length === 0 || entries.length > 400) return false;
    for (const item of shaders) {
      if (!Array.isArray(item) || item.length !== 2) return false;
      const [stage, seq] = item;
      if ((stage !== 0 && stage !== 1) || !Array.isArray(seq) || seq.length === 0) return false;
      for (const idx of seq) {
        if (!Number.isInteger(idx) || idx < 0 || idx >= lines.length) return false;
      }
    }
    for (const entry of entries) {
      if (!Array.isArray(entry) || (entry.length !== 2 && entry.length !== 4)) return false;
      const [vsIdx, fsIdx] = entry;
      if (
        !Number.isInteger(vsIdx) || vsIdx < 0 || vsIdx >= shaders.length || shaders[vsIdx][0] !== 0 ||
        !Number.isInteger(fsIdx) || fsIdx < 0 || fsIdx >= shaders.length || shaders[fsIdx][0] !== 1
      ) {
        return false;
      }
      if (entry.length === 4) {
        const [, , varyings, mode] = entry;
        if (
          !Array.isArray(varyings) || varyings.length === 0 ||
          !varyings.every(v => typeof v === 'string' && v.length > 0) ||
          (mode !== 35980 && mode !== 35981)
        ) {
          return false;
        }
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
    if (retireTimer) {
      clearTimeout(retireTimer);
      retireTimer = null;
    }
    ready.clear();
    preVert.clear();
    preFrag.clear();
    vertUses.clear();
    fragUses.clear();
    context = null;
    listening = false;
    encountersStarted = false;
    stats.active = false;
  }

  function buildSource(lines, seq) {
    const out = new Array(seq.length);
    for (let i = 0; i < seq.length; i++) out[i] = lines[seq[i]];
    return out.join('\n');
  }

  // Mirror the pinned 4.8 WebGL 2 attributes on the *same* canvas.
  // Submit the full first-battle catalogue while pack, filesystem and Wasm prepare.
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
    // All first-battle programs are now queued during prime() so quick entry
    // never misses Wave-1 shaders or stalls active combat with tail submissions.
  }

  function submit(gl) {
    if (!catalogue) return;
    const [lines, shaders, entries] = catalogue;
    catalogue = null;
    if (!gl || gl.isContextLost() || !gl.getExtension('KHR_parallel_shader_compile')) return;
    const required = new Set();
    for (const entry of entries) {
      required.add(entry[0]);
      required.add(entry[1]);
    }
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
        const fsKey = entry.length === 4 ? fsText + '\0' + tfKey(entry[2], entry[3]) : fsText;
        program = gl.createProgram();
        if (!program) break;
        gl.attachShader(program, objs[vsIdx]);
        gl.attachShader(program, objs[fsIdx]);
        if (entry.length === 4) {
          gl.transformFeedbackVaryings(program, entry[2], entry[3]);
        }
        gl.linkProgram(program);

        let byFs = ready.get(vsText);
        if (!byFs) {
          byFs = new Map();
          ready.set(vsText, byFs);
        }
        let bucket = byFs.get(fsKey);
        if (!bucket) {
          bucket = [];
          byFs.set(fsKey, bucket);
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
    if (!listening && gl.canvas) {
      listening = true;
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

  // Load later-encounter programs while retaining still-unused prelinked
  // programs so later waves never miss a variant that was already compiled.
  // When no encounter URL is supplied, retire unused starter programs now.
  async function encounters(url) {
    const gl = context;
    if (!url) {
      retire();
      return;
    }
    if (!gl || gl.isContextLost() || encountersStarted) return;
    encountersStarted = true;
    const data = await download(url);
    if (!data || gl.isContextLost() || context !== gl) return;
    const [lines, shaders, entries] = data;
    function step() {
      if (gl.isContextLost() || context !== gl || !entries.length) return;
      catalogue = [lines, shaders, entries.splice(0, 2)];
      submit(gl);
      if (context === gl && entries.length) setTimeout(() => requestAnimationFrame(step), 50);
    }
    requestAnimationFrame(step);
    retireTimer = setTimeout(() => { entries.length = 0; retire(); }, 600000);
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

  function tf(gl, program, vars, bufferMode) {
    if (gl === context && !gl.isContextLost() && ready.size && vars && vars.length) {
      tfInfo.set(program, tfKey(vars, bufferMode));
      return;
    }
    flushDeferred(gl, pairs.get(program));
    pairs.delete(program);
  }

  function skip(gl, program) {
    flushDeferred(gl, pairs.get(program));
    pairs.delete(program);
    tfInfo.delete(program);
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
    const tfTag = tfInfo.get(program) || '';
    pairs.delete(program);
    tfInfo.delete(program);
    if (gl === context && !gl.isContextLost() && pair && pair.length === 2) {
      const vs = pair[0].vert ? pair[0] : pair[1].vert ? pair[1] : null;
      const fs = !pair[0].vert ? pair[0] : !pair[1].vert ? pair[1] : null;
      if (vs && fs && vs.text && fs.text) {
        const fsKey = tfTag ? fs.text + '\0' + tfTag : fs.text;
        const byFs = ready.get(vs.text);
        const bucket = byFs ? byFs.get(fsKey) : null;
        if (bucket && bucket.length) {
          const compiled = bucket.pop();
          if (!bucket.length) {
            byFs.delete(fsKey);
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
    tf,
    skip,
    link,
    normalize,
    stats,
  };
})();
window.VoidfirePrograms = VoidfirePrograms;
