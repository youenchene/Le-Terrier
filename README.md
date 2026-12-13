# Le Terrier

**Le Terrier** is an experiment for the Atari 2600 and the Joyboard, a balance board made by Amiga. The game was built with **GPT-6.3 Astra**.

Catch blue rabbits by moving the white crosshair over them as you descend into the burrow. It’s quite easy with a joystick. The Joyboard makes it harder: you shift your weight to aim, then regain your balance to stop the crosshair on the rabbit.

| Title screen | Level 1 · One rabbit | Level 2 · Two rabbits |
|:---:|:---:|:---:|
| ![Le Terrier title with a blue rabbit](docs/screenshots/title.png) | ![A blue rabbit beside the crosshair in a tunnel of orange rings](docs/screenshots/rings.png) | ![Two rabbits in a blue rectangular tunnel](docs/screenshots/passage.png) |
| **Level 3 · Three rabbits** | **Level 4 · Four rabbits** | **JBAM finale** |
| ![Three rabbits in a purple spiral](docs/screenshots/spiral.png) | ![Four rabbits among green diamonds](docs/screenshots/diamonds.png) | ![JBAM shouting “Touches pas à mes lapins !”](docs/screenshots/jbam.png) |

*Captured in Stella using the PAL ROM.*

## How to play

[Download all three ROMs](https://github.com/youenchene/Le-Terrier/releases/latest/download/Le-Terrier-ROMs.zip) or choose the one that matches your console. Each ROM uses the 32 KiB F4 cartridge format.

| TV standard | ROM | Refresh rate |
|---|---|---|
| SECAM | [Le-Terrier-SECAM.bin](https://github.com/youenchene/Le-Terrier/releases/latest/download/Le-Terrier-SECAM.bin) | 50 Hz |
| PAL | [Le-Terrier-PAL.bin](https://github.com/youenchene/Le-Terrier/releases/latest/download/Le-Terrier-PAL.bin) | 50 Hz |
| NTSC | [Le-Terrier-NTSC.bin](https://github.com/youenchene/Le-Terrier/releases/latest/download/Le-Terrier-NTSC.bin) | 60 Hz |

- **Atari 2600:** Plug the Joyboard or joystick into the left port. Press RESET on the console or Fire on the joystick to start.
- **Stella:** Press F2 or Space to start.

## Scoring and progression

Catch as many blue rabbits as you can before time runs out. The faster you catch each one, the more points you earn.

More rabbits appear as you descend. Aim for the closest one, then move straight to the next. Play again to beat your high score!

## Building and testing

Building the ROMs requires Python 3, DASM and Make. The `release` target also requires `zip`.

```sh
make -j3 release        # Build three .bin files and Le-Terrier-ROMs.zip
make play TV=SECAM      # Launch Stella; PAL and NTSC are also available
make check              # Run two rounds per standard in Stella libretro on Apple silicon
make capture TV=PAL     # Save video highlights and screenshots with FFmpeg
make record TV=PAL      # Record a live session with uv and pygame
make web                # Build the standalone HTML page with npm and Node.js
```

`refrain.py` generates the melody in 20 ms steps. The six active cartridge banks hold the four tunnels, the entrance and the finale. The last two F4 banks mirror the finale.

## License

The original **Le Terrier** code is released under [The Unlicense](LICENSE).
You can use, modify and redistribute it, including for commercial purposes.
Third-party components, including the 6502.ts emulator embedded in the HTML page, retain their own licenses.
