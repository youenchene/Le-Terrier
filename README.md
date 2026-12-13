# Le Terrier

**Le Terrier** est une expérience de jeu pour l’Atari 2600 et le Joyboard, la planche d’équilibre fabriquée par Amiga. Le jeu a été réalisé avec **GPT-6.3 Astra**.

Le but : attraper les lapins bleus en déplaçant un viseur blanc dans le terrier. C’est assez facile avec un joystick. Avec le Joyboard, c’est plus difficile : il faut déplacer son poids pour viser, puis retrouver l’équilibre pour s’arrêter sur le lapin.

## Jouer

[Télécharger les trois ROMs](https://github.com/youenchene/Le-Terrier/releases/latest/download/Le-Terrier-ROMs.zip) ou choisir celle qui correspond à la console. Chaque ROM utilise une cartouche F4 de 32 Kio.

| Standard | ROM | Fréquence |
|---|---|---|
| SECAM | [Le-Terrier-SECAM.bin](https://github.com/youenchene/Le-Terrier/releases/latest/download/Le-Terrier-SECAM.bin) | 50 Hz |
| PAL | [Le-Terrier-PAL.bin](https://github.com/youenchene/Le-Terrier/releases/latest/download/Le-Terrier-PAL.bin) | 50 Hz |
| NTSC | [Le-Terrier-NTSC.bin](https://github.com/youenchene/Le-Terrier/releases/latest/download/Le-Terrier-NTSC.bin) | 60 Hz |

Brancher le Joyboard au port gauche et démarrer avec RESET ou le bouton de tir d’un
joystick. Dans Stella, utiliser F2 ou Espace. Le fichier [Le-Terrier.html](https://github.com/youenchene/Le-Terrier/releases/latest/download/Le-Terrier.html)
permet aussi de jouer hors ligne avec les flèches ou une manette.

## Déroulement d’une partie

- À 2:40 au compteur, diriger le viseur blanc vers le lapin bleu.
  La prise vaut 9 points, puis un point de moins par demi-seconde, minimum 1.
  Seul le lapin attrapé se déplace et le bonus repart à 9.
- À 2:00, 1:20 et 0:40, le décor change et un lapin supplémentaire apparaît.
- À 0:00, JBAM s’anime pendant 15 secondes. Le refrain continue sur les scores.
- Rejouer pour vérifier que le meilleur score reste en mémoire tant que
  la console est alimentée.

## Compilation et tests

Python 3, DASM et Make suffisent pour produire les ROMs.

```sh
make -j3 release        # trois fichiers .bin et Le-Terrier-ROMs.zip
make play TV=SECAM      # Stella, également PAL ou NTSC
make check              # deux parties par standard, Stella libretro sur Mac ARM
make capture TV=PAL     # extraits vidéo et captures, avec FFmpeg
make record TV=PAL      # enregistrement interactif avec uv et pygame
make web                # page autonome, avec npm et Node.js
```

`refrain.py` génère les notes par pas de 20 ms. Les six banques actives
contiennent les quatre décors, l’entrée et la finale. Les deux dernières
banques de la cartouche F4 reprennent la finale.

## Licence

Le code original de **Le Terrier** est publié sous [The Unlicense](LICENSE).
Vous pouvez l’utiliser, le modifier et le redistribuer, y compris à des fins commerciales.
Les composants tiers, notamment l’émulateur 6502.ts intégré à la page HTML, conservent leurs licences respectives.
