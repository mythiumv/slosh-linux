"""Prints every emoji the font can draw as JSON, from the dictionaries that come with Plasma:
[[emoji, name, group, search text, [other skin tones]], ...]
emoji.py [language]"""
import ctypes, ctypes.util, json, os, struct, subprocess, sys, zlib

FOLDER = next((d for d in (p + "/plasma/emoji/" for p in (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":") + ["/usr/share"]) if os.path.isdir(d)), "")
TONES = "\U0001F3FB\U0001F3FC\U0001F3FD\U0001F3FE\U0001F3FF"
# Two people of different tones are written out, while the plain pair is one character
PAIRS = {"👩‍🤝‍👩": "👭", "👨‍🤝‍👨": "👬", "👩‍🤝‍👨": "👫", "🫱‍🫲": "🤝", "🧑‍❤‍🧑": "💑", "🧑‍❤‍💋‍🧑": "💏", "🧑‍🐰‍🧑": "👯", "👨‍🐰‍👨": "👯‍♂", "👩‍🐰‍👩": "👯‍♀",
    "🧑‍🫯‍🧑": "🤼", "👨‍🫯‍👨": "🤼‍♂", "👩‍🫯‍👩": "🤼‍♀"}

def dictionary(name):
    """content, name, group, keywords of each"""
    with open(FOLDER + name + ".dict", "rb") as f: data = zlib.decompress(f.read()[4:])
    at = 4
    def number():
        nonlocal at
        at += 4
        return struct.unpack_from("<I", data, at - 4)[0]
    def words():
        nonlocal at
        size = number(); at += size
        return data[at - size:at].decode()
    return [(words(), words(), number(), [words() for _ in range(number())]) for _ in range(struct.unpack_from("<I", data)[0])]

def drawable():
    """Tells whether the emoji font has one picture for it. Joined ones it lacks would fall apart."""
    try:
        font = subprocess.run(["fc-match", "-f", "%{file}", "emoji"], capture_output=True, text=True, timeout=5).stdout
        hb = ctypes.CDLL(ctypes.util.find_library("harfbuzz") or "libharfbuzz.so.0")
        P = ctypes.c_void_p
        def call(name, back, *kinds):
            f = getattr(hb, name); f.restype, f.argtypes = back, kinds
            return f
        face = call("hb_face_create", P, P, ctypes.c_uint)(call("hb_blob_create_from_file", P, ctypes.c_char_p)(font.encode()), 0)
        if not call("hb_face_get_glyph_count", ctypes.c_uint, P)(face): return lambda text: True
        shaper, buffer = call("hb_font_create", P, P)(face), call("hb_buffer_create", P)()
        clear, add = call("hb_buffer_clear_contents", None, P), call("hb_buffer_add_utf8", None, P, ctypes.c_char_p, ctypes.c_int, ctypes.c_uint, ctypes.c_int)
        guess, shape = call("hb_buffer_guess_segment_properties", None, P), call("hb_shape", None, P, P, P, ctypes.c_uint)
        infos = call("hb_buffer_get_glyph_infos", ctypes.POINTER(ctypes.c_uint32), P, ctypes.POINTER(ctypes.c_uint))
    except (OSError, AttributeError, subprocess.SubprocessError): return lambda text: True
    def test(text):
        raw, count = text.encode(), ctypes.c_uint()
        clear(buffer); add(buffer, raw, len(raw), 0, len(raw)); guess(buffer); shape(shaper, buffer, None, 0)
        found = infos(buffer, ctypes.byref(count))
        return count.value == 1 and found[0] != 0      # The first number of each is its picture
    return test

def bare(text): return "".join(c for c in text if c not in TONES and c != "\uFE0F")
def toned(text): return any(c in TONES for c in text)

def main(language):
    names = ["en"]
    for name in (language, language.split("_")[0]):
        if name != "en" and os.path.exists(FOLDER + name + ".dict"): names.insert(0, name); break
    books = [dictionary(n) for n in names]
    local = {e[0]: e for e in books[0]}
    can, plain, others = drawable(), {}, {}
    for emoji, name, group, words in books[-1]:
        if not can(emoji): continue
        if toned(emoji): others.setdefault(PAIRS.get(bare(emoji), bare(emoji)), []).append(emoji); continue
        mine = local.get(emoji, ("", name, 0, []))
        text = " ".join(dict.fromkeys([mine[1], *mine[3], name, *words])).lower()
        plain[bare(emoji)] = [emoji, mine[1] or name, group, text]
    return [e + [others.get(k, [])] for k, e in plain.items()]

if __name__ == "__main__":
    lang = sys.argv[1] if len(sys.argv) > 1 else (os.environ.get("LC_ALL") or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or "en").split(".")[0].split("@")[0]
    json.dump(main(lang), sys.stdout, ensure_ascii=False, separators=(",", ":"))
