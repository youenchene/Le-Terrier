"""MisterJBam portraits adapted from the two supplied references.

Each row has one foreground ink. The colour transitions, glasses and beard
are therefore representable by a real TIA, without temporal dithering.
"""

PALETTES = {
    # cap dark / mid / light / visor; skin; frames; eyes; moustache; beard
    "SECAM": "04 04 04 04 0c 04 0e 0e 0e 0e 0a 0e",
    "PAL":   "62 64 66 44 2a 64 0e 0c 0e 0c bA 0e",
    "NTSC":  "42 44 46 34 1a 44 0e 0c 0e 0c 9a 0e",
}

# Each half is drawn from the outer edge towards the nose.
CAP = [
    (0, ".......###"),
    (1, ".....#####"),
    (2, "...#######"),
    (2, "..########"),
    (1, "..####...#"),
    (1, "..#####.##"),
    (1, "..####..##"),
    (0, ".#########"),
    (3, "..########"),
    (0, "....######"),
]
FACE = [
    (4, "..#######."),
    (4, "..##....##"),
    (5, "..########"),
    (6, "...######."),
    (6, "...###..#."),
    (6, "...###..#."),
    (5, "....####.."),
    (4, "...##...##"),
    (7, ".....####."),
    (8, "...#######"),
    (8, "...####..."),
    (7, "...###..##"),
    (8, "...#######"),
    (8, "...#.#####"),
    (9, "....######"),
    (9, ".....####."),
    (10, "......#.##"),
    (11, "........##"),
]


def portrait(pose):
    head = CAP + FACE
    # Clenched jaw, syllables, a full shout, recoil and a blink.
    if pose:
        head[10:12] = [(4, "..####...#"), (4, "..##..####")]
        head[13:16] = [(6, "...###...."), (6, "...####..#"), (6, "....###..#")]
    if pose in (2, 3, 4, 5, 6):
        size = (0, 0, 2, 3, 4, 5, 3)[pose]
        for j in range(size):
            head[20+j] = (8, "....##...." if j else "...####...")
        if size >= 3:
            head[19+size] = (1, ".......###")
    if pose == 7:
        head[13:16] = [(5, ".........."), (6, "...#####.."), (5, "..........")]
    if pose in (4, 5):
        head[10] = (1, "..####...#")
        head[17] = (1, "....##..##")
    blank = (0, "." * 40)
    if pose != 5:
        yield blank
    for i, (color, half) in enumerate(head):
        face = half + half[::-1]
        if i in (8, 9):
            face = face[:16] + "#" * (7 if i == 8 else 5) + ".."
        if i in (4, 5, 6):
            face = face[:6] + ("...#..##", "#.#.#..#", "..##..##")[i-4] + face[14:]
        if i in (12, 16):
            face = "." * 20  # black glasses
        face = face.strip(".") if i < 8 else face
        if len(face) > 16 and i not in (8, 9):
            face = ".." + face[2:-2] + ".."
        row = list(face.center(40, "."))
        if pose in (3, 4, 5, 6):
            # Sound rays spread with the opening jaw.
            if i in (14, 15, 20, 25, 26):
                length = 2 + (pose in (4, 5)) * 2
                start = 3 + (i in (15, 25))*2
                row[start:start+length] = "#" * length
                row[40-start-length:40-start] = "#" * length
        if pose in (4, 6):
            shift = 1 if pose == 4 else -1
            row = row[shift:] + row[:shift]
        yield color, "".join(row)
    yield blank
    if pose == 5:
        yield blank


def render(tv, emit, pack, font):
    colors = list(bytes.fromhex(PALETTES[tv]))
    rows = []

    def add(line, ink):
        assert len(line) == 40
        bits = [c in "#1" for c in line]
        rows.append(pack(bits[:20]) + pack(bits[20:]) + [ink])

    for pose in range(8):
        for color, line in portrait(pose):
            add(line, colors[color])
    assert len(rows) == 240
    for i, data in enumerate(zip(*rows)):
        print("    ALIGN 256")
        emit(f"Face{i}", data)
    print("    ALIGN 256")
    # 48-pixel caption with the grave accent in the interline gap.
    lines = ["0"*48]*3
    for label in ("TOUCHES PAS", "À MES LAPINS !"):
        if "À" in label:
            lines += ["1" + "0"*47]*2 + ["01" + "0"*46]*2
        for y in range(5):
            words = ["0".join(f"{int(font[c][y]):03b}" for c in word) for word in label.split()]
            bits = "000".join(words[:-1]) + "00" + words[-1]
            assert len(bits) <= 48
            lines.extend([bits.center(48, "0")] * 3)
    lines += ["0"*48]*(42-len(lines))
    for i in range(6):
        emit(f"Quote{i}", [int(row[i*8:i*8+8], 2) for row in lines])
    # Compress each phrase to 15 ticks, preserving the opening and closing poses.
    phrases = [
        "00001111711122221111", "12334321234433221170",
        "11234456543211233211", "12345456565432117711",
        "11112233321111770011", "22345465655434322111",
        "12332344321123443211", "11234555556543217711",
        "12233456543234434321", "12345565656555554321",
    ]
    assert all(len(p) == 20 for p in phrases)
    emit("Poses", [p[round(i*19/14)] for p in phrases for i in range(15)])
