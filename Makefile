SYSTEMS = SECAM PAL NTSC
TV ?= SECAM
ROM = build/Le-Terrier-$(TV).bin
ROMS = $(foreach t,$(SYSTEMS),build/Le-Terrier-$(t).bin)

.PHONY: all play capture record check setup release web
all: $(ROMS)

release: all
	zip -qj -FS Le-Terrier-ROMs.zip $(ROMS)

build/refrain.inc: refrain.py
	@mkdir -p build
	python3 refrain.py

# F4 requires eight banks. Mirror the red-cap finale in the last two slots.
$(ROMS): build/Le-Terrier-%.bin: plongee.asm plongee.py boss.asm guardian.py intro.asm build/refrain.inc
	@set -e; for bank in 0 1 2 3 4 5; do \
	  dir=build/Plongee-$*/$$bank; mkdir -p $$dir; \
	  python3 -B plongee.py $$bank $* > $$dir/art.inc; \
	  dasm plongee.asm -f3 -D$*=1 -DBANK=$$bank -o$$dir/cart.bin -s$$dir/cart.sym -l$$dir/cart.lst -I$$dir -Ibuild; \
	done
	cat build/Plongee-$*/[0-5]/cart.bin build/Plongee-$*/5/cart.bin build/Plongee-$*/5/cart.bin > $@
	@test "$$(wc -c < $@)" -eq 32768

setup:
	brew install dasm stella ffmpeg uv

play: $(ROM)
	@mkdir -p captures
	stella -format $(TV) -lc JOYSTICK -snapsavedir "$(CURDIR)/captures" $(ROM)

stella_libretro.dylib:
	@mkdir -p build
	curl -fsSLo build/stella.zip https://buildbot.libretro.com/nightly/apple/osx/arm64/latest/stella_libretro.dylib.zip
	unzip -o build/stella.zip $@

capture: $(ROM) stella_libretro.dylib
	python3 capture.py $(ROM)

record: $(ROM) stella_libretro.dylib
	uv run --with pygame-ce==2.5.8 python capture.py $(ROM) --live

check: all stella_libretro.dylib
	@set -e; for rom in $(ROMS); do python3 capture.py $$rom --check; done

web: all
	npm install --prefix build/web 6502.ts@1.1.4 esbuild@0.28.2
	python3 player.py
