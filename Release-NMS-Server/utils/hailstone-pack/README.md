# Voidforged creature pack (Hailstone M2)

`VoidforgedRyzom-pack.zip`: unzip over Hailstone's `textures\default` folder. Contents:

- **Ryzom fauna**, races 10000-10099 and 10200-10257 (Ryzom Core, CC-BY-SA 3.0 / FAL 1.3). Includes Goo-infected copies and boss ("Elder") copies. 10257 Goo Bodoc is our own Goo version.
- **Toys**, races 10100-10199.
- **Sketchfab creatures**, races 10300-10302: Minotaur Berserker, Red Dragon (CC BY-NC; VF is non-commercial), Monster Orc.

Creature names were checked by eye in game (Ryzom's data has no English names). See `utils/scripts/rift/CUSTOM_REGISTRY.md`.
`ryzom_race_ids.json` pins each Ryzom shape to its race and display number.

Sounds: Ryzom's own sounds are not free to ship, so each creature borrows a stock EQ race's sounds through its `like =` line: wolf, horse, mammoth, beetle, wasp, griffin, crab, man-eating plant, rat, gorilla or tiger.

Credits for every model are in `CREDITS.txt`. They must ship with the pack.
