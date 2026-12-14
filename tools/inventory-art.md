# Изображения инвентаря

Атлас предметов создан встроенным инструментом ImageGen с прозрачным фоном. При замене сверяй границы предметов в `scripts/inventory_menu.gd`. Героя рисует отдельная камера в `scripts/inventory_portrait.gd`. Она использует модель и скелет из `assets/models/Driver.glb`. Режим `--snapshots` сохраняет четыре вида экипировки и снимок из игры в `build`.

```sh
godot --path . --resolution 1440x900 --fixed-fps 30 --script tests/inventory.gd -- --snapshots --guest-garden
```

## Предметы

[Атлас предметов](../assets/inventory/items.png)

```text
Create one TRANSPARENT PNG game inventory texture atlas, exactly 4 columns by 2 rows, wide horizontal canvas 2:1, ideally 2048x1024. It is a grid of eight separate, real, photographed everyday objects from rural Russia, each cut out perfectly with alpha, no background. Nothing drawn. They should look like high-end photogrammetry items, physically real materials and honest wear, slightly dusty. Unified warm soft daylight from upper left, subtle cool bounce, crisp tack-sharp focus, natural slightly muted colors, no glow, no cast shadows outside the objects. No sticker edges, no panels, no gridlines, no extra objects, no hands. Each object is optically centered inside its equal square with about 10% clear padding all around. The relative scale varies to fill each cell equally. Keep them separated, especially in the center. Top row centers at x=12.5%, 37.5%, 62.5%, 87.5%, y=25%. Left to right, exactly:
1. One worn brass house key on a silver steel split ring with a small attached scratched dark red enamel tag carrying a tiny cream numeral 7, diagonal, teeth down left.
2. One half-used closed vintage Russian cardboard safety matchbox with a beautiful faded red and ivory pine forest illustration on its printed paper label, visible coarse brown striker strip on the side, tilted, slightly worn corners.
3. One small weathered glossy analog color photograph, white border, of a blue timber dacha with a slate roof and birch trees in October, worn bent corner, slightly rotated.
4. One green hammered enamel Soviet vacuum flask, shiny brushed stainless-steel cup cap, chipped paint, narrow neck, diagonally oriented.
Bottom row centers same x positions, y=75%. Left to right, exactly:
5. Short chunky industrial pocket flashlight with ribbed black rubber grip and scratched ochre orange collar and a glass reflector facing slightly toward us, OFF, diagonally oriented.
6. Single imperfect red and yellow garden apple with one leaf on its short stem, natural speckles and soft highlights.
7. Old moss green canvas hiking rucksack with soft sagging fabric folds, tan leather buckles and flap pockets, seen three-quarter front.
8. Worn chestnut brown leather cross-body field satchel, single flap with a brass clasp and its shoulder strap gathered neatly behind it, three-quarter front.
Make each object easily recognizable at small scale, it is critical to use real-camera photographic detail, not stylized illustrations or vector icons. Transparent empty space between all items. No captions.
```
