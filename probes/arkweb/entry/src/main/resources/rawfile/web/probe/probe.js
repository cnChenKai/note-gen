// V-05..V-08 page side. Each result is one console line "[PROBE] <key> <json>", picked up by the
// native onConsole handler. Plain JS, no build step.
(function () {
  'use strict';
  var out = document.getElementById('out');
  function report(key, value) {
    var line = key + ' ' + (typeof value === 'string' ? value : JSON.stringify(value));
    out.textContent += line + '\n';
    console.log('[PROBE] ' + line);
  }
  function withTimeout(p, ms) {
    return Promise.race([p, new Promise(function (_, rej) { setTimeout(function () { rej(new Error('timeout ' + ms + 'ms')); }, ms); })]);
  }
  function attempt(fn, ms) {
    return withTimeout(Promise.resolve().then(fn), ms || 5000)
      .then(function (v) { return { ok: true, v: typeof v === 'string' ? v.slice(0, 120) : v }; },
            function (e) { return { ok: false, err: String(e && e.message || e).slice(0, 160) }; });
  }
  function pct(arr, p) {
    var s = arr.slice().sort(function (a, b) { return a - b; });
    return +s[Math.min(s.length - 1, Math.floor(s.length * p))].toFixed(2);
  }
  // Tiny wasm module: (func (export "add") (param i32 i32) (result i32) local.get 0 local.get 1 i32.add)
  var ADD_WASM = new Uint8Array([0, 97, 115, 109, 1, 0, 0, 0, 1, 7, 1, 96, 2, 127, 127, 1, 127, 3, 2, 1, 0,
    7, 7, 1, 3, 97, 100, 100, 0, 0, 10, 9, 1, 7, 0, 32, 0, 32, 1, 106, 11]);

  // ---------------------------------------------------------------- V-06 capability matrix
  function v06() {
    var r = {};
    r.href = location.href;
    r.origin = location.origin;
    r.ua = navigator.userAgent;
    r.isSecureContext = window.isSecureContext;
    r.subtle = typeof (window.crypto && crypto.subtle);
    r.ls = typeof window.localStorage;
    r.clipboard = typeof navigator.clipboard;
    r.clipboardRead = typeof (navigator.clipboard && navigator.clipboard.readText);
    r.mediaRecorder = typeof window.MediaRecorder;
    r.getUserMedia = typeof (navigator.mediaDevices && navigator.mediaDevices.getUserMedia);
    r.speechSynthesis = typeof window.speechSynthesis;
    r.SpeechRecognition = typeof (window.SpeechRecognition || window.webkitSpeechRecognition);
    r.visualViewport = typeof window.visualViewport;
    r.registerProperty = typeof (window.CSS && CSS.registerProperty);
    r.cssHas = CSS.supports('selector(:has(a))');
    r.colorMix = CSS.supports('color', 'color-mix(in srgb, red 50%, blue)');
    r.dvh = CSS.supports('height', '100dvh');
    r.layer = typeof window.CSSLayerBlockRule;
    r.structuredClone = typeof window.structuredClone;
    r.BroadcastChannel = typeof window.BroadcastChannel;
    r.OffscreenCanvas = typeof window.OffscreenCanvas;
    r.CompressionStream = typeof window.CompressionStream;
    r.IntlSegmenter = typeof (window.Intl && Intl.Segmenter);
    r.ResizeObserver = typeof window.ResizeObserver;
    r.wasm = typeof window.WebAssembly;
    // Case-fold table size (V-04 finding: Node 22 / Unicode 17 = 1488, Rust 1.100 / Unicode 18 = 1508).
    var changed = 0;
    for (var cp = 0; cp <= 0x10ffff; cp++) {
      if (cp >= 0xd800 && cp <= 0xdfff) continue;
      var ch = String.fromCodePoint(cp);
      if (ch.toLowerCase() !== ch) changed++;
    }
    r.lowerChangedCount = changed;
    r.finalSigma = 'Σ/ΑΣ'.toLowerCase() === 'σ/ας';
    report('V06 static', r);

    var types = ['audio/webm', 'audio/webm;codecs=opus', 'audio/mp4', 'audio/ogg', 'audio/wav'];
    var mr = {};
    types.forEach(function (t) { mr[t] = window.MediaRecorder ? MediaRecorder.isTypeSupported(t) : null; });
    report('V06 MediaRecorder.isTypeSupported', mr);

    try {
      var runs = Number(localStorage.getItem('probe.runs') || '0');
      localStorage.setItem('probe.runs', String(runs + 1));
      report('V06 localStorage previousRuns', { previousRuns: runs, note: 'run app twice; second run must show >= 1' });
    } catch (e) {
      report('V06 localStorage previousRuns', { err: String(e) });
    }

    var tests = [
      ['crypto.randomUUID', function () { return crypto.randomUUID(); }],
      ['subtle.digest', function () { return crypto.subtle.digest('SHA-256', new Uint8Array([1, 2, 3])).then(function (b) { return b.byteLength; }); }],
      ['subtle.aesgcm', function () {
        return crypto.subtle.generateKey({ name: 'AES-GCM', length: 256 }, false, ['encrypt']).then(function (k) {
          return crypto.subtle.encrypt({ name: 'AES-GCM', iv: new Uint8Array(12) }, k, new Uint8Array(16));
        }).then(function (c) { return c.byteLength; });
      }],
      ['subtle.ed25519', function () { return crypto.subtle.generateKey({ name: 'Ed25519' }, false, ['sign']).then(function () { return 'ok'; }); }],
      ['sessionStorage', function () { sessionStorage.setItem('p', '1'); return sessionStorage.getItem('p'); }],
      ['indexedDB', function () {
        return new Promise(function (res, rej) {
          var q = indexedDB.open('probe', 1);
          q.onupgradeneeded = function () { q.result.createObjectStore('s'); };
          q.onerror = function () { rej(q.error); };
          q.onsuccess = function () {
            var tx = q.result.transaction('s', 'readwrite');
            tx.objectStore('s').put('v', 'k');
            tx.oncomplete = function () { res('put ok'); };
            tx.onerror = function () { rej(tx.error); };
          };
        });
      }],
      ['wasm.instantiate', function () { return WebAssembly.instantiate(ADD_WASM).then(function (m) { return m.instance.exports.add(2, 3); }); }],
      // Run 3: streaming still failed after setResponseHeader('Content-Type'); show what the page actually sees.
      ['wasm.fetch content-type', function () { return fetch('/probe/add.wasm').then(function (r) { return r.headers.get('content-type'); }); }],
      ['wasm.instantiateStreaming', function () {
        return WebAssembly.instantiateStreaming(fetch('/probe/add.wasm')).then(function (m) { return m.instance.exports.add(4, 5); });
      }],
      ['worker.module', function () { return workerRun(new Worker('/probe/worker-module.js', { type: 'module' })); }],
      ['worker.classic+wasm', function () { return workerRun(new Worker('/probe/worker-classic.js')); }],
      ['clipboard.writeText', function () { return navigator.clipboard.writeText('probe').then(function () { return 'ok'; }); }],
      ['fetch.blocked-external', function () { return fetch('https://example.com/').then(function (r) { return 'status ' + r.status; }); }]
    ];
    return tests.reduce(function (p, t) {
      return p.then(function () { return attempt(t[1], 8000).then(function (res) { report('V06 ' + t[0], res); }); });
    }, Promise.resolve());
  }
  function workerRun(w) {
    return new Promise(function (res, rej) {
      w.onmessage = function (e) { res(e.data); w.terminate(); };
      w.onerror = function (e) { rej(new Error(e.message || 'worker error')); };
      w.postMessage('go');
    });
  }

  // ---------------------------------------------------------------- V-07 bridge security
  function bridgeView() {
    var b = window.ohosBridge;
    var r = { type: typeof b };
    if (b) {
      ['ping', 'echo', 'denied', 'call'].forEach(function (m) { r[m] = typeof b[m]; });
      try { r.pingResult = b.ping(); } catch (e) { r.pingErr = String(e); }
      try { r.deniedResult = b.denied(); } catch (e) { r.deniedErr = String(e); }
    }
    return r;
  }
  function frameTest(name, setup) {
    return withTimeout(new Promise(function (res) {
      function onMsg(e) {
        if (e.data && e.data.probeFrame === name) { window.removeEventListener('message', onMsg); res(e.data); }
      }
      window.addEventListener('message', onMsg);
      var f = document.createElement('iframe');
      f.style.cssText = 'width:1px;height:1px;border:0';
      setup(f);
      document.body.appendChild(f);
    }), 6000).then(function (d) { report('V07 frame ' + name, d); },
                   function (e) { report('V07 frame ' + name, { err: String(e) }); });
  }
  var CHILD = function (name) {
    return '<script>var b=window.ohosBridge,r={probeFrame:"' + name + '",origin:self.origin,href:String(location.href).slice(0,60),type:typeof b};' +
      'if(b){try{r.ping=b.ping()}catch(e){r.pingErr=String(e)}}parent.postMessage(r,"*");<\/script>';
  };
  function v07() {
    var self = bridgeView();
    report('V07 self', self);
    return attempt(function () { return window.ohosBridge.echo('hello'); }).then(function (r) {
      report('V07 self echo(Promise)', r);
    }).then(function () {
      return frameTest('srcdoc', function (f) { f.srcdoc = CHILD('srcdoc'); });
    }).then(function () {
      return frameTest('srcdoc-sandboxed', function (f) { f.setAttribute('sandbox', 'allow-scripts'); f.srcdoc = CHILD('srcdoc-sandboxed'); });
    }).then(function () {
      return frameTest('blob', function (f) { f.src = URL.createObjectURL(new Blob([CHILD('blob')], { type: 'text/html' })); });
    }).then(function () {
      return frameTest('evil-iframe', function (f) { f.src = 'https://evil.local/probe/evil.html?frame=1'; });
    });
  }

  // ---------------------------------------------------------------- V-08 throughput
  var SIZES = [[64, 200], [4096, 200], [1048576, 20], [10485760, 3]];
  function proxyBench() {
    return SIZES.reduce(function (p, s) {
      return p.then(function () {
        var payload = 'a'.repeat(s[0]);
        var times = [];
        var i = 0;
        function one() {
          if (i++ >= s[1]) return Promise.resolve();
          var t0 = performance.now();
          // Device run 1: chaining .then on the proxy's returned Promise stopped after one round;
          // adopt it into a native Promise first.
          return Promise.resolve(window.ohosBridge.echo(payload)).then(function (back) {
            if (back.length !== payload.length) throw new Error('length mismatch');
            times.push(performance.now() - t0);
            return one();
          });
        }
        return Promise.resolve().then(one).then(function () {
          report('V08 proxy ' + s[0] + 'B', { n: times.length, p50: pct(times, 0.5), p95: pct(times, 0.95) });
        }, function (e) { report('V08 proxy ' + s[0] + 'B', { err: String(e) }); });
      });
    }, Promise.resolve());
  }
  var port = null;
  var portWaiters = [];
  window.addEventListener('message', function (e) {
    if (e.data === '__init_port__' && e.ports && e.ports[0]) {
      port = e.ports[0];
      port.onmessage = function (ev) { var w = portWaiters.shift(); if (w) w(ev.data); };
    }
  });
  function portRoundTrip(msg) {
    return new Promise(function (res) { portWaiters.push(res); port.postMessage(msg); });
  }
  function portBench() {
    return withTimeout(new Promise(function (res) {
      (function wait() { if (port) res(); else setTimeout(wait, 100); })();
    }), 10000).then(function () {
      return SIZES.reduce(function (p, s) {
        return p.then(function () {
          var times = [];
          var i = 0;
          function one() {
            if (i++ >= s[1]) return Promise.resolve();
            var buf = new Uint8Array(s[0]).buffer;
            var t0 = performance.now();
            return portRoundTrip(buf).then(function (back) {
              if (!(back instanceof ArrayBuffer) || back.byteLength !== s[0]) throw new Error('bad echo ' + typeof back);
              times.push(performance.now() - t0);
              return one();
            });
          }
          return withTimeout(Promise.resolve().then(one), 60000).then(function () {
            report('V08 port ArrayBuffer ' + s[0] + 'B', { n: times.length, p50: pct(times, 0.5), p95: pct(times, 0.95) });
          }, function (e) { report('V08 port ArrayBuffer ' + s[0] + 'B', { err: String(e) }); });
        });
      }, Promise.resolve());
    }, function (e) { report('V08 port', { err: 'no port: ' + e }); });
  }
  function streamTest() {
    if (!port) return Promise.resolve();
    var COUNT = 6000; // 10 ms x 6000 = 60 s, as in VERIFICATION-PLAN V-08
    var got = 0, lastSeq = -1, outOfOrder = 0, maxGap = 0, lastT = 0, longTasks = 0;
    var po = null;
    try {
      po = new PerformanceObserver(function (l) {
        l.getEntries().forEach(function (e) { if (e.duration > 50) longTasks++; });
      });
      po.observe({ entryTypes: ['longtask'] });
    } catch (e) { report('V08 longtask observer', { err: String(e) }); }
    return new Promise(function (res) {
      port.onmessage = function (ev) {
        var d = ev.data;
        var now = performance.now();
        if (typeof d === 'string' && d.indexOf('stream-end:') === 0) {
          if (po) po.disconnect();
          res({ sent: Number(d.slice(11)), got: got, outOfOrder: outOfOrder, maxGapMs: +maxGap.toFixed(1), longTasksOver50ms: longTasks });
          return;
        }
        var seq = Number(String(d).split('|')[0]);
        if (seq !== lastSeq + 1) outOfOrder++;
        lastSeq = seq;
        if (lastT) maxGap = Math.max(maxGap, now - lastT);
        lastT = now;
        got++;
      };
      port.postMessage('stream:10:' + COUNT);
    }).then(function (r) { report('V08 stream 10ms x ' + COUNT, r); });
  }

  // ---------------------------------------------------------------- run
  document.getElementById('copy').addEventListener('click', function () {
    attempt(function () { return navigator.clipboard.writeText('probe-gesture').then(function () { return 'ok'; }); })
      .then(function (r) { report('V06 clipboard.writeText(gesture)', r); });
  });
  report('START', { t: new Date().toISOString() });
  v06().then(v07).then(proxyBench).then(portBench).then(streamTest).then(function () {
    report('DONE', 'probe');
    // V-07 (d): main-frame navigation to an outside site must be stopped by onLoadIntercept.
    setTimeout(function () { location.href = 'https://example.com/'; }, 200);
    setTimeout(function () { report('V07 main-nav-after-2s still-here', location.href); }, 2200);
  }, function (e) { report('FATAL', String(e && e.stack || e)); report('DONE', 'probe'); });
})();
