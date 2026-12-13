# Le Terrier

- Read `README.md` for gameplay rules, controls and console setup.
- Edit the source files at the repository root. `build/`, `captures/`, `Le-Terrier.html` and ZIP archives are generated outputs.
- When changing rendering, check the 76-cycle budget per scanline and account for 6502 page crossings. Keep the F4 bank-switching gateways in `plongee.asm` at identical addresses across all banks.
- When changing timing, preserve real-time durations at both 50 and 60 Hz. Keep the assertions in `capture.py` and the finale shortcut in `player.js` in sync with the RAM counters.
- After changing the game, run `make check` on an Apple silicon Mac. Report Stella results separately from tests on a physical console with a Joyboard.
- For releases, run `make release` followed by `make web`. Verify that the ROMs downloaded from the HTML page and extracted from the ZIP match the three 32 KiB builds byte for byte. Keep the TV standard last in `Le-Terrier-<STANDARD>.bin` because `capture.py` reads it from the suffix.
