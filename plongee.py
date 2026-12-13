"""Generate F4 cartridge banks with TV-specific colour ramps."""
import math
import sys

level = int(sys.argv[1])
tv = sys.argv[2]


def emit(label, data):
    print(label)
    for i in range(0, len(data), 16):
        print("    byte " + ",".join(map(str, data[i:i+16])))


def pack(bits):
    return [sum(int(b) << i for i, b in enumerate(part))
            for part in ([0]*4 + bits[:4], bits[4:12][::-1], bits[12:])]


def solid(x, y, phase):
    if level == 4:
        r = math.hypot(x / 12, (y - 48) / 22) / (.55, .92, 1.4, 1.94)[phase]
        return r >= 1 and (r < 1.16 or (int(x)*13 + y*7) % 31 < 3 or y in (12, 13))
    t = phase / 4
    dy = (y - 44) / 2.25
    r = math.hypot(x, dy)
    if level == 0:
        return r > 3 and (math.log(r)*2 - t) % 1 < .19
    if level == 1:
        z = max(x, abs(dy))
        return z > 3 and (abs(x - abs(dy)) < .55 or (z/6 - t) % 1 < .15)
    if level == 2:
        return r > 3 and (r/8 + math.atan2(dy, x)/math.pi - t) % 1 < .21
    return r > 3 and ((x + abs(dy))/7 - t) % 1 < .24 and (x - abs(dy)) % 6 < 4


font = dict(zip("0123456789: ", "75557 26227 71747 71717 55711 74717 74757 71111 75757 75717 02020 00000".split()))
font.update(dict(zip("LETRIFUSCOBN", "44447 74647 72222 65655 72227 74644 55557 74717 74447 75557 65656 57775".split())))
font["A"] = "25755"
font["D"] = "65556"
font.update(H="55755", P="65644", M="57555", **{"!": "22202", "À": "25755"})


def text(label, wide=False):
    for row in range(5):
        line = "0".join(f"{int(font[c][row]):03b}" for c in label)
        if wide:
            line = "".join(c*2 for c in line)
        yield line.center(40, "0")


def block(lines, color):
    for line in lines:
        bits = list(map(int, line.center(40, "0")))
        art.append(pack(bits[:20]) + pack(bits[20:]) + [color])


if level >= 5:
    from guardian import render
    render(tv, emit, pack, font)
    sys.exit()

art = []
block([""], 0)
block(text("LE", True), "Gold")
block([""], 0)
logo = {"T": "f2222", "E": "f8e8f", "R": "e9eca", "I": "72227"}
block(("0".join(f"{int(logo[c][row], 16):04b}" if c != "I" else
                f"{int(logo[c][row]):03b}" for c in "TERRIER") for row in range(5)), "$0e")
block([""]*2, 0)
block([f"{b:08b}" for b in (66,102,102,36,126,219,255,126,60,126,102)], "Blue")
block([""], 0)
assert len(art) == 26
headline = {
    "J": ("0111", "0010", "0010", "1010", "0100"),
    "B": ("1110", "1001", "1110", "1001", "1110"),
    "M": ("10001", "11011", "10101", "10001", "10001"),
    "'": ("01", "10", "00", "00", "00"),
}
for letter in "A T":
    headline[letter] = [f"{int(row):03b}" for row in font[letter]]
for label in ("SCORE BEST", "RECORD"):
    block([""], 0)
    block(("0".join(headline[c][y] for c in "JBAM T'A") for y in range(5)), "Gold")
    block([""], 0)
    block(["001" + "0"*19 + "1"], "Gold")  # acute accents on both Es
    block(text("ECLATE"), "Gold")
    block([""], 0)
    block(text(label), "$0e")
assert len(art) == 64
for i, values in enumerate(zip(*art)):
    emit(f"Art{i}", values)

# Six adjacent player copies. Three scanlines per glyph row, with narrower
# spaces than the large playfield font so FIRE OR RESET fits in 48 pixels.
def small(label):
    for row in range(5):
        words = ["0".join(f"{int(font[c][row]):03b}" for c in word) for word in label.split()]
        line = "000".join(words).center(48, "0")
        assert len(line) == 48
        yield from [line] * 3


prompts = []
for action in ("TO START", "TO CONTINUE"):
    prompts += ["0"*48] * 2 + list(small("FIRE OR RESET"))
    prompts += ["0"*48] * 3 + list(small(action)) + ["0"*48]
for i in range(6):
    if i % 3 == 0:
        print(f"    ORG ${0xf800 + (i//3)*256:04x}")
    emit(f"Small{i}", [int(row[i*8:i*8+8], 2) for row in prompts])

# Each glyph occupies a 4-bit cell. PF0 and PF2 shift in reverse order.
digits = [int(c)*2 for key in "0123456789: " for c in font[key]]
emit("Normal", digits)
emit("Reverse", [int(f"{d:04b}"[::-1], 2) for d in digits])

print("    ORG $fa80")
for phase in range(4):
    rows = [pack([solid(19.5-i, y, phase) for i in range(20)]) for y in range(88)]
    for p, values in enumerate(zip(*rows)):
        emit(f"F{phase}P{p}", values)

# SECAM encodes hue with the luminance bits; do not shade those codes.
ramps = {
    "NTSC": ["42 44 34 36 28 1a 1c", "82 84 96 98 aa bc ac",
             "62 64 66 58 5a 4c 4e", "d2 d4 c6 c8 ca da ec", "c4 c6 c8 da dc ec 1c"],
    "PAL": ["62 64 44 46 48 2a 2c", "d2 d4 b6 b8 9a 9c bc",
            "a2 a4 a6 88 8a 6c 6e", "52 54 56 58 3a 3c 2c", "54 56 58 3a 3c 2c 2e"],
}
if tv == "SECAM":
    gradient = [[4, 10, 6, 8, 8][level]] * 88
else:
    colors = bytes.fromhex(ramps[tv][level])
    gradient = [colors[min(6, int(abs(y-43.5)/6.25))] for y in range(88)]
emit("Gradient", gradient)
