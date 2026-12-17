"""Golden vectors for V-04 from INDEPENDENT implementations (not NoteGen's Rust):
libsodium (PyNaCl) XChaCha20-Poly1305, argon2-cffi Argon2id, pyca/cryptography X25519 + HKDF,
Python uuid5 / hashlib / unicodedata. All keys are synthetic test values.

Run: python core-v04/tests/gen_vectors.py > core-v04/tests/vectors.json
"""
import base64
import hashlib
import json
import unicodedata
import uuid

from argon2.low_level import Type, hash_secret_raw
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric.x25519 import X25519PrivateKey
from cryptography.hazmat.primitives.kdf.hkdf import HKDF
from nacl.bindings import crypto_aead_xchacha20poly1305_ietf_encrypt as xc_encrypt


def b64u(b: bytes) -> str:
    return base64.urlsafe_b64encode(b).rstrip(b"=").decode()


key = bytes([0x01] * 32)
workspace_id = "00000000-0000-4000-8000-000000000001"
aead = []
for i, (pt, aad) in enumerate([
    ("hello", ""),
    ("中文明文，含 emoji ✈️ 与换行\n第二行", "object:v1:abc"),
    ("x" * 1000, "workspace-name:v1"),
    ("", "blob:v1:" + workspace_id),
]):
    nonce = bytes((i * 31 + j) & 0xFF for j in range(24))
    ct = xc_encrypt(pt.encode(), aad.encode(), nonce, key)
    packed = nonce + ct
    aead.append({
        "key": b64u(key), "plaintext": pt, "aad": aad, "nonce": b64u(nonce),
        "ciphertext": b64u(ct), "ciphertext_hash": b64u(hashlib.sha256(ct).digest()),
        "packed": b64u(packed), "packed_hash": b64u(hashlib.sha256(packed).digest()),
    })

argon = []
for pw, salt, m, t, p in [("correct horse battery staple", bytes(range(16)), 19456, 2, 1),
                          ("口令-中文", bytes(range(100, 132)), 8192, 3, 1)]:
    out = hash_secret_raw(pw.encode(), salt, time_cost=t, memory_cost=m, parallelism=p, hash_len=32, type=Type.ID, version=19)
    argon.append({"passphrase": pw, "salt": b64u(salt), "memory_kib": m, "iterations": t, "parallelism": p, "key": b64u(out)})

# Workspace key wrapping: X25519(ephemeral, recipient) -> HKDF-SHA256(salt="notegen-workspace-key-v1", info=aad) -> XChaCha20-Poly1305
recipient = X25519PrivateKey.from_private_bytes(bytes(range(32, 64)))
ephemeral = X25519PrivateKey.from_private_bytes(bytes(range(64, 96)))
raw = lambda k: k.public_key().public_bytes(serialization.Encoding.Raw, serialization.PublicFormat.Raw)
shared = ephemeral.exchange(recipient.public_key())
aad_wrap = "workspace-key:v1:" + workspace_id
wrapping = HKDF(algorithm=hashes.SHA256(), length=32, salt=b"notegen-workspace-key-v1", info=aad_wrap.encode()).derive(shared)
ws_key = bytes(range(200, 232))
wnonce = bytes(range(24))
wct = xc_encrypt(ws_key, aad_wrap.encode(), wnonce, wrapping)
wrap = {
    "recipient_private": b64u(recipient.private_bytes(serialization.Encoding.Raw, serialization.PrivateFormat.Raw, serialization.NoEncryption())),
    "recipient_public": b64u(raw(recipient)),
    "ephemeral_public": b64u(raw(ephemeral)), "nonce": b64u(wnonce), "ciphertext": b64u(wct),
    "aad": aad_wrap, "workspace_key": b64u(ws_key),
}

paths = []
for p in ["笔记/旅行✈️.md", "cafe\u0301.md", "café.md", "A/Readme.md", "B/README.md", "dir\\sub\\x.md", "İstanbul/ΣΊΣΥΦΟΣ.md", "Straße.md"]:
    nfc = unicodedata.normalize("NFC", p).replace("\\", "/")
    paths.append({
        "input": p, "normalized": nfc,
        "case_folded_python_lower": nfc.lower(),
        "import_object_id": str(uuid.uuid5(uuid.UUID(workspace_id), nfc)),
    })
structured = []
for dom, k in [("tag", "工作/项目"), ("mark", "42"), ("conversation", "quick-record:9f1c"), ("setting", "theme")]:
    ident = unicodedata.normalize("NFC", f"{dom}/{k}")
    structured.append({"domain": dom, "local_key": k, "id": str(uuid.uuid5(uuid.UUID(workspace_id), ident))})

print(json.dumps({
    "sha256": [{"input": s, "b64u": b64u(hashlib.sha256(s.encode()).digest())} for s in ["abc", "", "中文"]],
    "aead": aead, "argon2id": argon, "wrap": wrap, "workspace_id": workspace_id,
    "paths": paths, "structured": structured,
    "rejected_paths": ["", "/abs", "../up", "a/../b", "CON.md", "com1.txt", "x:y.md", "trail.", "trail ", "a\u0001b"],
}, ensure_ascii=False, indent=1))
