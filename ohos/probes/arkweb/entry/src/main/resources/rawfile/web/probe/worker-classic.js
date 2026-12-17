// V-06: classic Worker with inline WASM (NoteGen's /plugin-runtime.js does the same).
var ADD_WASM = new Uint8Array([0, 97, 115, 109, 1, 0, 0, 0, 1, 7, 1, 96, 2, 127, 127, 1, 127, 3, 2, 1, 0,
  7, 7, 1, 3, 97, 100, 100, 0, 0, 10, 9, 1, 7, 0, 32, 0, 32, 1, 106, 11]);
self.onmessage = function () {
  WebAssembly.instantiate(ADD_WASM).then(function (m) {
    self.postMessage({ classic: true, add: m.instance.exports.add(20, 22) });
  }, function (e) {
    self.postMessage({ classic: true, wasmErr: String(e) });
  });
};
