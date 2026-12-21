# 3D-printed parts

Read when a printed part changes. The limits below are defaults for a 0.4 mm nozzle: the limits of the project
(`CLAUDE.md`, requirements, measurements) win. `to calibrate` marks a limit backed by too few prints.

| Rule | Default limit |
|---|---|
| Smallest feature, in height | 3 layers (0.6 mm at 0.2 mm) |
| Plain wall, rim or strip | 2 line widths |
| Wall that holds something (lid, board, screw) | 2 mm |
| Overhang to flag | over 45° from vertical |
| Text engraved on the bed face | strokes ≥ 3 line widths, islands (counters of A, 8, B) ≥ 1.5 mm, to calibrate |

## Rules

- **Orientation:** never `mirror()` a part into its print position: it flips its handedness and the print no longer
  fits. Use `rotate()`. After changing a print transform, compare the part with the assembly (for example the sign of
  the xy moment of its vertices).
- **Bed:** check the bounding box of the part, as printed, against the real bed of the printer. Flag every new
  overhang over the limit.
- **Thin features:** a slicer drops what is thinner than a line without a warning, and OpenSCAD says nothing either.
  Typical cases: the rim left by a counterbore, the strip between two windows. Prefer a notch through a free edge,
  closed by the mating part, to a window with a long one-layer strip that gets supports.
- **Text:** size decides on the bed face: large letters print well, small labels come out as dots. The slicer's
  elephant foot compensation shrinks small islands further on the first layer. Below the limit, put the label on a
  vertical face.
- **Fit:** clearances depend on the printer, the filament and the layer height: measure them again when one changes.
- **Assembly order:** split the parts so that boards are fully soldered on the bench before they go in. Walk the
  build order once with the parts closed: can the iron, the screwdriver and the connectors still reach?

## Checks

- Turn each limit the model can compute (wall, strip, gap between labels, part size) into an `assert` in the model.
- Report each rule as met, not met or not checked.
- Never declare a part printable, or free of supports, from the model source alone: only the slicer shows the first
  layer, the supports, the bridges and the dropped features.
