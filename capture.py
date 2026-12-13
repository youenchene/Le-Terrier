"""Run the real cartridge with scripted joystick input via Stella's libretro ABI."""
import ctypes as c
from pathlib import Path
import subprocess
import sys
import tempfile
import time

rom = Path(sys.argv[1])
check = "--check" in sys.argv
live = "--live" in sys.argv
tv = rom.stem.split("-")[-1].lower().encode()
fps = 60 if tv == b"ntsc" else 50
core = c.CDLL("./stella_libretro.dylib")
uint, ptr, size = c.c_uint, c.c_void_p, c.c_size_t
buttons = set()
sound = bytearray()
frame = None


class Game(c.Structure):
    _fields_ = [("path", c.c_char_p), ("data", c.c_char_p), ("size", size), ("meta", ptr)]


class AV(c.Structure):
    _fields_ = [("dimensions", uint * 4), ("aspect", c.c_float),
                ("rate", c.c_double), ("audio", c.c_double)]


@c.CFUNCTYPE(c.c_bool, uint, ptr)
def environment(command, data):
    if command == 15:  # GET_VARIABLE
        var = c.cast(data, c.POINTER(c.c_char_p))
        if var[0] == b"stella_console":
            var[1] = tv
            return True
    if command == 10:  # SET_PIXEL_FORMAT
        return c.cast(data, c.POINTER(uint))[0] == 1
    return False


@c.CFUNCTYPE(None, ptr, uint, uint, size)
def video(data, width, height, pitch):
    global frame, dimensions
    if data:
        dimensions = f"{width}x{height}"
        frame = b"".join(c.string_at(data + i * pitch, width * 4) for i in range(height))


@c.CFUNCTYPE(size, ptr, size)
def audio(data, count):
    sound.extend(c.string_at(data, count * 4))
    return count


@c.CFUNCTYPE(None)
def poll():
    pass


@c.CFUNCTYPE(c.c_int16, uint, uint, uint, uint)
def joystick(port, device, index, key):
    return int(port == 0 and device == 1 and key in buttons)


core.retro_set_environment(environment)
core.retro_set_video_refresh(video)
core.retro_set_audio_sample_batch(audio)
core.retro_set_input_poll(poll)
core.retro_set_input_state(joystick)
core.retro_init()
data = rom.read_bytes()
game = Game(bytes(rom.resolve()), data, len(data), None)
core.retro_load_game.restype = c.c_bool
assert core.retro_load_game(c.byref(game))
core.retro_set_controller_port_device(0, 1)
core.retro_get_memory_data.restype = c.POINTER(c.c_ubyte)
av = AV()
core.retro_get_system_av_info(c.byref(av))
out = Path("captures") / rom.stem
out.parent.mkdir(exist_ok=True)


def record():
    import pygame as pg

    pg.mixer.pre_init(round(av.audio), -16, 2, 1024, allowedchanges=0)
    pg.init()
    display = pg.display.set_mode((768, 576))
    pg.display.set_caption("Le Terrier • REC • F12 snapshot • Esc save & quit")
    clock = pg.time.Clock()
    pad = pg.joystick.Joystick(0) if pg.joystick.get_count() else None
    name = out.parent / (out.name + time.strftime("-%Y%m%d-%H%M%S"))
    channel = pg.mixer.Channel(0) if pg.mixer.get_init() else None
    with tempfile.TemporaryDirectory() as tmp:
        video_file = Path(tmp) / "game.mp4"
        pcm = Path(tmp) / "game.pcm"
        encoder = None
        n = 0
        while True:
            events = pg.event.get()
            keys = pg.key.get_pressed()
            if n and (keys[pg.K_ESCAPE] or any(e.type == pg.QUIT for e in events)):
                break
            buttons.clear()
            if keys[pg.K_SPACE] or (pad and pad.get_numbuttons() and pad.get_button(0)):
                buttons.add(0)
            if keys[pg.K_F2]:
                buttons.add(3)
            for key, code in zip((pg.K_UP, pg.K_DOWN, pg.K_LEFT, pg.K_RIGHT), range(4, 8)):
                if keys[key]:
                    buttons.add(code)
            if pad:
                dx, dy = pad.get_hat(0) if pad.get_numhats() else (0, 0)
                if pad.get_numaxes() >= 2:
                    dx += pad.get_axis(0)
                    dy -= pad.get_axis(1)
                if abs(dx) > .5:
                    buttons.add(7 if dx > 0 else 6)
                if abs(dy) > .5:
                    buttons.add(4 if dy > 0 else 5)
            start = len(sound)
            core.retro_run()
            if channel and len(sound) > start:
                channel.queue(pg.mixer.Sound(buffer=bytes(sound[start:])))
            if not encoder:
                encoder = subprocess.Popen([
                    "ffmpeg", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "bgr0",
                    "-s", dimensions, "-r", str(fps), "-i", "-", "-vf",
                    "scale=768:576:flags=neighbor,setsar=1", "-pix_fmt", "yuv420p",
                    "-c:v", "libx264", "-preset", "veryfast", "-crf", "14", video_file],
                    stdin=subprocess.PIPE)
            encoder.stdin.write(frame)
            image = pg.image.frombuffer(frame, tuple(map(int, dimensions.split("x"))), "BGRA")
            image.set_alpha(None)
            display.blit(pg.transform.scale(image, display.get_size()), (0, 0))
            pg.display.flip()
            if any(e.type == pg.KEYDOWN and e.key == pg.K_F12 for e in events):
                pg.image.save(display, f"{name}-{n}.png")
            n += 1
            clock.tick(fps)
        encoder.stdin.close()
        if encoder.wait():
            raise RuntimeError("video capture failed")
        pg.quit()
        pcm.write_bytes(sound)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-i", video_file, "-f", "s16le",
                        "-ar", str(round(av.audio)), "-ac", "2", "-i", pcm, "-c:v", "copy",
                        "-ar", "48000", name.with_suffix(".mp4")], check=True)
        print("Saved", name.with_suffix(".mp4"))


def round_demo(stream):
    """Run the full hunt; keep short clips from each level and both menus."""
    first = None
    previous = 0
    samples = {}
    clips = bytearray()
    menu_frames = 7 * fps
    finale = 175 * fps
    target = 0
    caught = set()
    poses = set()
    for n in range(finale + 2 * menu_frames):
        sound.clear()
        core.retro_run()
        ram = core.retro_get_memory_data(2)
        x, y, bx, by, state, tick, elapsed, fraction, award, age = ram[:10]
        points = int("".join(map(str, ram[10:15])))
        buttons.clear()
        if n == menu_frames:
            buttons.add(0)
        if state == 1 and first is None:
            first = n
        if n > menu_frames + 5:
            assert first is not None, "Fire did not start game"
        t = n - first if first is not None else n - menu_frames - 1
        if t < 0:
            if n > 5:
                assert state == 0
        elif t < 160 * fps:
            assert state == 1 and (elapsed, fraction) == divmod(t, fps), (t, ram[:10])
            assert tick == t % 256
            count = 1 + elapsed // 40
            assert ram[83] + 1 == count
            positions = list(zip(ram[84:84+count], ram[88:88+count]))
            if t % (40*fps) == 0 and tv == b"secam":
                # Verify the on-screen copies, not just their RAM coordinates.
                width = int(dimensions.split("x")[0])
                pixels = [(i//4 % width, i//4//width) for i in range(0, len(frame), 4)
                          if frame[i] > 220 and max(frame[i+1:i+3]) < 64]
                top = min(y for _, y in pixels) - 2*positions[0][1]
                for left, row in positions:
                    hits = [x for x, y in pixels if 0 <= y-top-2*row < 22]
                    assert hits and min(hits) == left-3, (positions, hits[:8])
            if points != previous:
                assert points - previous == max(1, 9 - (t-last_catch)//(fps//2))
                changed = [i for i in range(count) if positions[i] != old[i]]
                assert len(changed) == 1
                caught.add((count, changed[0]))
                target = (target + 1) % count
                last_catch = t
            old = positions
            bx, by = positions[target]
            if t == 0:
                last_catch = 0
            previous = points
            if t % 32 < 24 and not 5 * fps <= t < 10 * fps:
                if abs(bx-x) > 5:
                    buttons.add(7 if bx > x else 6)
                if abs(by-y) > 4:
                    buttons.add(5 if by > y else 4)
        elif t < finale:
            assert state == 3 and points == previous, (t, ram[:10])
            if t % (fps//10) == 0:
                poses.add(hash(frame))
            if t % 8 < 4:
                buttons.update((0, 3, 5, 6))
        else:
            assert state == 2 and ram[10:15] == ram[15:20] and points > 0
        if t >= 160 * fps:
            assert ram[81] == ((t-160*fps+1)//(fps//10)) % 140, (t, ram[81])
        if t in [-fps, 3*fps, 41*fps, 81*fps, 121*fps, 161*fps, 173*fps, 176*fps]:
            samples[t//fps] = frame
        if t == 165*fps + 3*fps//5:
            samples[165] = frame
        if not check and (t < 5*fps or 40 <= t//fps < 43 or 80 <= t//fps < 83
                          or 120 <= t//fps < 123 or t >= 159*fps):
            stream.write(frame)
            clips.extend(sound)
    assert len(poses) >= 6 and len(caught) == 10, (len(poses), caught)
    colors = [set(img[i:i+4] for i in range(0, len(img), 4))
              for sec, img in samples.items() if 0 < sec < 160]
    assert len(set(map(frozenset, colors))) == 4, colors
    if tv == b"secam":
        assert all(any(c[0] > 220 and max(c[1:3]) < 64 for c in palette) for palette in colors)
    else:
        assert all(len(palette) >= 10 for palette in colors)
    buttons.add(3)
    for _ in range(6):
        core.retro_run()
    ram = core.retro_get_memory_data(2)
    assert ram[4] == 1 and ram[7] > 0 and not any(ram[10:15]) and any(ram[15:20])
    if check:
        # A lower second round must retain the record and show both values.
        buttons.clear()
        best = ram[15:20]
        for _ in range(finale):
            sound.clear()
            core.retro_run()
        ram = core.retro_get_memory_data(2)
        assert ram[4] == 2 and ram[15:20] == best and not any(ram[10:15])
        assert frame != samples[176]
    sound[:] = clips
    print(rom.name, previous, "points, 1–4 rabbits, 15s finale,", len(poses), "poses, music continued")
    if not check:
        for sec, image in samples.items():
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "rawvideo",
                            "-pix_fmt", "bgr0", "-s", dimensions, "-i", "-", "-vf",
                            "scale=768:576:flags=neighbor,setsar=1", "-frames:v", "1",
                            f"{out}-{sec}.png"], input=image, check=True)


if "--music" in sys.argv:
    # Record one full refrain directly from the emulated cartridge.
    buttons.add(0)
    for _ in range(161*fps):
        sound.clear()
        core.retro_run()
        if core.retro_get_memory_data(2)[4] == 3:
            break
    else:
        raise RuntimeError("JBAM finale did not start")
    buttons.clear()
    for _ in range(14*fps):
        core.retro_run()
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar",
                    str(round(av.audio)), "-ac", "2", "-i", "-", "-af",
                    "highpass=f=30,afade=t=out:st=13.95:d=0.05", "-ar", "48000",
                    "-b:a", "160k", out.with_suffix(".mp3")], input=sound, check=True)
    core.retro_unload_game()
    core.retro_deinit()
    sys.exit()

if live:
    record()
    core.retro_unload_game()
    core.retro_deinit()
    sys.exit()

with tempfile.TemporaryDirectory() as tmp:
    raw = Path(tmp) / "frames"
    pcm = Path(tmp) / "sound"
    with raw.open("wb") as stream:
        round_demo(stream)
    assert abs(av.rate - fps) < 1
    if not check:
        pcm.write_bytes(sound)
        cmd = ["ffmpeg", "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt",
               "bgr0", "-s", dimensions, "-r", str(fps), "-i", raw,
               "-f", "s16le", "-ar", str(round(av.audio)), "-ac", "2", "-i", pcm]
        scale = "scale=768:576:flags=neighbor,setsar=1"
        subprocess.run(cmd + ["-vf", scale, "-pix_fmt", "yuv420p", "-c:v", "libx264",
                              "-crf", "14", "-ar", "48000", out.with_suffix(".mp4")], check=True)
        subprocess.run(cmd + ["-ss", "3", "-vf", scale, "-frames:v", "1",
                              out.with_suffix(".png")], check=True)
core.retro_unload_game()
core.retro_deinit()
