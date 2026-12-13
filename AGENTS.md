# Le Terrier

- Lire `README.md` pour les règles du jeu, les commandes et les tests sur console.
- Modifier les sources à la racine. `build/`, `captures/`, `Le-Terrier.html` et les ZIP sont générés.
- Pour le rendu, vérifier le budget de 76 cycles par ligne et les franchissements de page du 6502. Les points de commutation F4 dans `plongee.asm` doivent rester aux mêmes adresses dans chaque banque.
- Pour les changements de durée, conserver le temps réel à 50 et 60 Hz. Synchroniser les assertions de `capture.py` et le raccourci de finale dans `player.js` avec les compteurs en RAM.
- Après une modification du jeu, lancer `make check` sur Mac ARM. Distinguer les résultats de Stella des tests sur console avec Joyboard.
- Pour livrer, lancer `make release` puis `make web`. Vérifier que les téléchargements HTML et le ZIP correspondent octet pour octet aux trois ROMs de 32 Kio. Garder le standard en dernier dans `Le-Terrier-<STANDARD>.bin` : `capture.py` le déduit du suffixe.
