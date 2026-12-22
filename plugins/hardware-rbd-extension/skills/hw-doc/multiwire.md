# Multi-wire diagram (rules)

An electrician-style multi-wire diagram ("schéma multifilaire"): every wire drawn from end to end, folio by folio,
so the builder crosses out each wire once it is done. Rules validated on trials; the project's `CLAUDE.md` wins
where it says otherwise. Wire numbers follow `patterns.md` (*Wire numbers*): frozen identifiers shared with the
assembly guide and the length table.

## Drawing

1. One number per wire, from one connection point to the next: a wire through a connector pair is two wires, two
   numbers. A wire that changes folio keeps its number.
2. One numbering source for the diagram, the assembly guide and the length table: `patterns.md`, *Wire numbers*.
3. Every wire is drawn black (colours make crossing out finished wires hard), with a small ring of the wire's colour
   at each end, next to the number.
4. GND and every supply (3V3, 5 V, VBAT…) drawn wire by wire: no common bar.
5. End symbols, in the legend of every folio:

   | Symbol | End |
   |---|---|
   | filled disc | JST male |
   | circle | JST female |
   | filled square | Dupont male |
   | hollow square | Dupont female |
   | filled triangle | soldered |

   A splice before a module pad (`patterns.md`, *Several wires on one point*) is marked with a `· splice` tag on the
   pad's terminal, also in the legend.

6. One physical zone (a leg, a column, a box) per A4 landscape folio. The frame is split in 10 numbered columns; a
   wire leaving the folio ends at the frame edge on the cross-reference `n → f.c`: wire `n` continues on folio `f`,
   frame column `c`.
7. Wire lengths are not on the drawing: they go in the length table, on its own folio.
8. A connector pair is drawn as two adjacent blocks (male / female) on the folio where it physically sits: a
   disconnection point, not a folio boundary. A half that is a module's own header (pins, no harness wire ends on
   it) is still drawn, with its pins in the same order as the mating half, and the folio key names the module: a
   generator that builds blocks from wire ends must add it.

## Readability (asserted by the generator)

The generator checks these and refuses to output a folio that breaks one, listing the offending wires:

- never two wires on one vertical, nor end to end on one track;
- the two block rows share one grid with interleaved slots, so neighbouring verticals are a full pitch apart, at
  least 2.5 mm on A4;
- no wire runs under a cross-reference label;
- a block is at least as wide as its name;
- every connector on a folio has both halves, adjacent in one row.

## Review

`doc-reviewer` renders every folio and checks rules 1-8 by eye and against the generator's wire data: same numbers
and ends as the guide and the length table, every cross-reference landing on a wire of the same number at the
named folio and column, every symbol in the legend. For rule 8 it checks the halves against the connector list, not
only against the wires: a connector with one half drawn (typically a housing whose mate is a module header) is a
finding.
