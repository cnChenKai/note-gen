// V-06: module Worker (NoteGen uses one for /markdown-lexer.js). A static import proves module loading works.
import { twice } from './mod-dep.js';
self.onmessage = () => {
  self.postMessage({ module: true, twice: twice(21), secure: self.isSecureContext, subtle: typeof self.crypto?.subtle });
};
