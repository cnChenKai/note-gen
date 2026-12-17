// Tauri 2 IPC 兼容层：让上游前端在 ArkWeb 里无需改动即可调用 invoke / 插件命令。
// 原生侧由 ArkTS 通过 javaScriptProxy 注入 window.ohosBridge.call(cmd, argsJson) -> Promise<string>。
// shortcut: 二进制走 base64 的 JSON，大文件会慢；M2 改 WebMessagePort 或自定义 scheme。
(function () {
  if (window.__TAURI_INTERNALS__) return;

  var INFO = window.__OHOS_INFO__ || {};
  var callbacks = {};
  var nextId = 1;
  var listeners = {}; // event -> { id: handlerCallbackId }
  var nextEventId = 1;
  var BRIDGE_ERR = 'ohosBridge not available';

  function transformCallback(cb, once) {
    var id = nextId++;
    callbacks[id] = function (arg) {
      if (once) delete callbacks[id];
      return cb && cb(arg);
    };
    return id;
  }
  function unregisterCallback(id) { delete callbacks[id]; }
  function runCallback(id, data) { var f = callbacks[id]; if (f) f(data); }

  // ---------- 路径（纯 JS，POSIX 语义） ----------
  function normalize(p) {
    var abs = p.charAt(0) === '/';
    var out = [];
    p.split('/').forEach(function (s) {
      if (!s || s === '.') return;
      if (s === '..') { if (out.length && out[out.length - 1] !== '..') out.pop(); else if (!abs) out.push('..'); return; }
      out.push(s);
    });
    var r = (abs ? '/' : '') + out.join('/');
    return r || (abs ? '/' : '.');
  }
  function join(paths) { return normalize(paths.filter(Boolean).join('/')); }
  function basename(p, ext) {
    var b = p.replace(/\/+$/, '').split('/').pop() || '';
    if (ext && b.slice(-ext.length) === ext) b = b.slice(0, -ext.length);
    return b;
  }
  function dirname(p) {
    var s = p.replace(/\/+$/, '');
    var i = s.lastIndexOf('/');
    if (i < 0) return '.';
    return i === 0 ? '/' : s.slice(0, i);
  }
  function extname(p) {
    var b = basename(p);
    var i = b.lastIndexOf('.');
    return i > 0 ? b.slice(i + 1) : '';
  }
  function resolvePaths(paths) {
    var r = '';
    for (var i = paths.length - 1; i >= 0 && r.charAt(0) !== '/'; i--) { if (paths[i]) r = paths[i] + (r ? '/' + r : ''); }
    return normalize(r);
  }

  // ---------- 与原生桥通信 ----------
  function bytesToB64(u8) {
    var s = '', CH = 0x8000;
    for (var i = 0; i < u8.length; i += CH) s += String.fromCharCode.apply(null, u8.subarray(i, i + CH));
    return btoa(s);
  }
  function b64ToBuf(b64) {
    var s = atob(b64), u = new Uint8Array(s.length);
    for (var i = 0; i < s.length; i++) u[i] = s.charCodeAt(i);
    return u.buffer;
  }
  function toBinary(args) {
    if (args instanceof ArrayBuffer) return new Uint8Array(args);
    if (ArrayBuffer.isView(args)) return new Uint8Array(args.buffer, args.byteOffset, args.byteLength);
    return null;
  }

  function callNative(cmd, args, options) {
    if (!window.ohosBridge) return Promise.reject(BRIDGE_ERR);
    var bin = toBinary(args);
    var payload = bin
      ? { __b64: bytesToB64(bin), headers: (options && options.headers) || {} }
      : (args || {});
    // Wrap first: on device (ArkWeb 7.0.0.114/.117) chaining .then directly on the Promise a javaScriptProxy
    // method returns did not behave like a standard Promise (V-08 loop ran 1 round; the frontend got the raw
    // '{"ok":..}' text instead of the parsed value and its app-lock check failed). Promise.resolve() fixed V-08.
    // UNVERIFIED in the docs (arkts-basic-components-web-attributes javaScriptProxy, API 26.0.0, says only that
    // a sync method may return a Promise); device runs: docs/audit/device/run-01, run-02.
    return Promise.resolve(window.ohosBridge.call(cmd, JSON.stringify(payload))).then(function (txt) {
      var r = JSON.parse(txt);
      if (r.err !== undefined) throw r.err;
      var d = r.ok;
      if (d && typeof d === 'object' && d.__b64 !== undefined) return b64ToBuf(d.__b64);
      return d === undefined ? null : d;
    });
  }

  // ---------- 事件总线 ----------
  function emitLocal(event, payload) {
    var m = listeners[event];
    if (!m) return;
    Object.keys(m).forEach(function (eid) {
      runCallback(m[eid], { event: event, id: Number(eid), payload: payload });
    });
  }

  var stubWarned = {};
  function stub(cmd, ret) {
    if (!stubWarned[cmd]) { stubWarned[cmd] = 1; console.warn('[ohos-shim] stub:', cmd); }
    return Promise.resolve(ret === undefined ? null : ret);
  }

  function invoke(cmd, args, options) {
    args = args || {};
    switch (cmd) {
      case 'plugin:path|join': return Promise.resolve(join(args.paths));
      case 'plugin:path|normalize': return Promise.resolve(normalize(args.path));
      case 'plugin:path|resolve': return Promise.resolve(resolvePaths(args.paths));
      case 'plugin:path|dirname': return Promise.resolve(dirname(args.path));
      case 'plugin:path|basename': return Promise.resolve(basename(args.path, args.ext));
      case 'plugin:path|extname': return Promise.resolve(extname(args.path));
      case 'plugin:path|is_absolute': return Promise.resolve(args.path.charAt(0) === '/');

      case 'plugin:event|listen': {
        var eid = nextEventId++;
        (listeners[args.event] = listeners[args.event] || {})[eid] = args.handler;
        return Promise.resolve(eid);
      }
      case 'plugin:event|unlisten': {
        var m = listeners[args.event];
        if (m) delete m[args.eventId];
        return Promise.resolve(null);
      }
      case 'plugin:event|emit': emitLocal(args.event, args.payload); return Promise.resolve(null);
      case 'plugin:event|emit_to': emitLocal(args.event, args.payload); return Promise.resolve(null);

      // __OHOS_INFO__ is written by the host before this script (pages/Index.ets, from the bundle info).
      case 'plugin:app|version': return Promise.resolve(INFO.version || '0.0.0');
      case 'plugin:app|name': return Promise.resolve(INFO.name || 'JotBrew');
      case 'plugin:app|tauri_version': return Promise.resolve('2.0.0');
      case 'plugin:app|identifier': return Promise.resolve(INFO.bundleName || '');
      case 'plugin:app|app_hide':
      case 'plugin:app|app_show':
      case 'plugin:app|set_app_theme':
      case 'plugin:app|set_dock_visibility': return stub(cmd);
    }
    if (cmd.indexOf('plugin:window|') === 0 || cmd.indexOf('plugin:webview|') === 0) {
      var falsy = /is_(maximized|fullscreen|minimized|decorated|focused|always_on_top|visible|resizable|closable)|is_devtools/;
      if (/scale_factor/.test(cmd)) return Promise.resolve(window.devicePixelRatio || 1);
      if (/inner_size|outer_size/.test(cmd)) return Promise.resolve({ width: window.innerWidth, height: window.innerHeight });
      if (/inner_position|outer_position/.test(cmd)) return Promise.resolve({ x: 0, y: 0 });
      if (/theme/.test(cmd)) return Promise.resolve(window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light');
      return stub(cmd, falsy.test(cmd) ? false : null);
    }
    return callNative(cmd, args, options);
  }

  window.__TAURI_INTERNALS__ = {
    invoke: invoke,
    transformCallback: transformCallback,
    unregisterCallback: unregisterCallback,
    runCallback: runCallback,
    callbacks: callbacks,
    convertFileSrc: function (path, protocol) {
      return 'https://appassets.local/__asset__/' + encodeURIComponent(path);
    },
    metadata: {
      currentWindow: { label: 'main' },
      currentWebview: { windowLabel: 'main', label: 'main' },
    },
    // @tauri-apps/api path.js sep()/delimiter() read these synchronously.
    plugins: { path: { sep: '/', delimiter: ':' } },
  };
  // 事件模块在注销时会读它
  window.__TAURI_EVENT_PLUGIN_INTERNALS__ = {
    unregisterListener: function (event, eventId) {
      var m = listeners[event];
      if (m) { unregisterCallback(m[eventId]); delete m[eventId]; }
    },
  };
  window.isTauri = true;

  var ua = navigator.userAgent || '';
  window.__TAURI_OS_PLUGIN_INTERNALS__ = {
    eol: '\n',
    platform: 'ohos',
    family: 'unix',
    os_type: 'linux',
    version: INFO.osVersion || (/OpenHarmony[ /]?([\d.]+)/i.exec(ua) || [])[1] || '7.0.0',
    arch: INFO.arch || 'aarch64',
    exe_extension: '',
  };

  // ---------- Back key ----------
  // The host calls onBack() on every system Back and acts on the answer: 'handled' (done here), 'exit' (move the
  // app to the background, the system default at an app's root) or 'history' (go back in web history).
  // Tab roots answer 'exit': behind them in history is only '/', which redirects straight back to the tab.
  var ROOTS = ['/', '/mobile/chat', '/mobile/writing', '/mobile/record', '/mobile/canvas'];
  function visible(el) { return !!(el && el.offsetParent !== null); }
  function onBack() {
    // 1. An open dialog, sheet, drawer or menu (Radix-based) closes on Escape, like a desktop Esc.
    var open = document.querySelector('[role="dialog"][data-state="open"],[role="alertdialog"][data-state="open"],' +
      '[role="menu"][data-state="open"],[role="listbox"][data-state="open"]');
    if (open) {
      var target = document.activeElement || document.body;
      target.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', code: 'Escape', keyCode: 27, bubbles: true, cancelable: true }));
      return 'handled';
    }
    var path = location.pathname.replace(/\/+$/, '').replace(/\.html$/, '') || '/';
    // 2. Writing tab with a note open: the editor is a view, not a route; use its own back button.
    if (path === '/mobile/writing') {
      // The file list has a header too; the editor's is the visible one next to the editor surface.
      var heads = document.querySelectorAll('#mobile-writing header.mobile-page-header');
      for (var i = 0; i < heads.length; i++) {
        var h = heads[i];
        if (visible(h) && h.parentElement && h.parentElement.querySelector('[contenteditable]')) {
          var btn = h.querySelector('button');
          if (visible(btn)) { btn.click(); return 'handled'; }
        }
      }
    }
    if (ROOTS.indexOf(path) >= 0) return 'exit';
    return 'history';
  }

  // ---------- Cold-start marker ----------
  // Tell the host once when the mobile shell (<main class="mobile-app-main">) has rendered: end of the
  // "cold start to home" measurement (PLAN M1 performance baseline).
  function watchHome() {
    var done = false;
    function check() {
      if (done || !document.querySelector('main.mobile-app-main')) return;
      done = true;
      obs.disconnect();
      requestAnimationFrame(function () {
        if (window.ohosBridge) {
          Promise.resolve(window.ohosBridge.call('ohos:perf|home', JSON.stringify({ path: location.pathname, t: performance.now() })))
            .then(function (txt) { window.__OHOS__.coldStartMs = JSON.parse(txt).ok; })
            .catch(function () {});
        }
      });
    }
    var obs = new MutationObserver(check);
    obs.observe(document, { childList: true, subtree: true });
  }
  watchHome();

  // 原生 -> 前端：事件 / 窗口尺寸等
  window.__OHOS__ = {
    emit: function (event, payload) { emitLocal(event, payload); },
    onBack: onBack,
  };
})();
