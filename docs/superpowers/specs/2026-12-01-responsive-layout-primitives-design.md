# Responsive Layout Primitives — Design

**Status:** approved 2026-12-01. Written while the author was away, so
every contested decision was recorded with the alternative that lost; the
three left open were then settled on the recommendation, as noted in that
section. Implementation plan follows.

**Goal:** Give flutter_dsl two layout widgets that adapt on their own —
`ResponsiveGrid` and `TwoPane` — so the most common responsive layouts stop
being something each user hand-rolls.

**Target version:** 2.1.0. Purely additive; no existing API changes.

---

## Why

The package helps you *choose a value* by window class (`Responsive.value`,
`.widget`, `.bucket`) and *hide* things (`visibleFrom` and friends). It has
no layout that adapts. The gap is visible in our own repository: the only
grid-shaped code anywhere is `example/lib/main.dart:515`, which computes a
column count with `Responsive.bucket<int>` and then draws coloured squares
with `.row()`. It demonstrates the helper; it does not lay out a grid,
because the package cannot.

That is the thing a reader evaluating this package against writing
`MediaQuery` by hand is looking for. Choosing a number by breakpoint is a
few lines either way. Laying out a grid that reflows, and a two-pane split
that collapses, is where a DSL earns its place.

---

## Scope

**In:**

- `ResponsiveGrid` — equal-width columns, count resolved either per window
  class or from a minimum item width.
- `TwoPane` — two children side by side above a breakpoint, stacked below
  it.

**Out, deliberately:**

- **List-detail navigation.** Selection state, back handling and "replace
  rather than stack" belong to the app, not a layout widget. `TwoPane` never
  hides a child. Callers who want replacement already have
  `Responsive.widget`.
- **Scrolling and slivers.** Both widgets lay out the children they are
  given and nothing else, so they compose into any page. Flutter's
  `GridView` already covers the lazy, scrolling case, and a
  `SliverResponsiveGrid` would double the surface for a case neither our
  example nor our docs site has needed.
- **Three or more panes.** `TwoPane` is the Material 3 pattern. A general
  n-pane splitter is a different widget with different questions
  (resizing, priorities, which pane drops first).

---

## `ResponsiveGrid`

Two ways to get a column count, one layout.

```dart
// By window size class. Cascades like Responsive.value: compact is
// required, anything omitted falls back to the nearest smaller class.
ResponsiveGrid(
  compact: 1,
  medium: 2,
  large: 4,
  spacing: 16,
  children: cards,
)

// By minimum item width. Fits as many columns as will hold that width.
ResponsiveGrid.extent(
  minItemWidth: 280,
  spacing: 16,
  children: cards,
)
```

### Which one is the default answer

`.extent` is the one to reach for, and the documentation will say so. A
grid of cards does not want "three columns"; it wants "cards no narrower
than 280". Stated that way it is correct in every slot without the author
thinking about it — including inside a 300dp sidebar on a 1600dp window,
which is the exact failure `ConstraintScope` exists to fix.

The per-class constructor stays because sometimes the count *is* the
requirement: a comparison table that must be two columns on a tablet
whatever the cards measure.

### Rebuild contract

This is the part that has to be right, because it is the package's claim.

| Constructor | Depends on | What rebuilds on a resize |
|---|---|---|
| `ResponsiveGrid(...)` | `context.windowSize` | nothing within a class; the grid once per class change |
| `ResponsiveGrid.extent(...)` | its own constraints | the arrangement, per layout; no child while the column count holds |

`.extent` cannot avoid re-running its layout callback — that is what
`LayoutBuilder` is — so the widget arranging the rows rebuilds whenever the
slot changes width. What it can avoid is rebuilding the children, and that
is the guarantee worth having: dragging an edge is free.

**It is free only while the column count holds.** The first draft claimed
no child is ever rebuilt, which is false, and the correction after that
was also wrong about why. Both were settled by measuring per child.

| | 20 resizes within one count | 2 → 3 columns |
|---|---|---|
| unkeyed cells (first implementation) | **0** | **2 of 4** |
| keyed cells (shipped) | **0** | **1 of 4** |

Per child on the crossing, unkeyed: `{a: 0, b: 0, c: 1, d: 1}`. The
explanation in the first correction — "the children whose cell lands in a
different `Row`" — fits `c` and not `d`: `d` stays in row 1 and merely
moves from child index 2 to index 0. **A `Row` reconciles by position in
its own child list**, so changing column is enough, and changing parent is
not required.

That also means keys can help, where the first correction said they could
not. The keys in that measurement were on the children, inside unkeyed
`Expanded` wrappers, and `Expanded` is what the `Row` actually matches.
Keying the **cell** — `Expanded(key: ValueKey(indexInChildren))` — drops
the crossing to `{a: 0, b: 0, c: 1, d: 0}`. `c` changes parent `Row` and
must mount fresh whatever the key; `d` is now matched by key inside the
reused `Row` and is left alone. The implementation keys its cells for
this reason.

What a caller should expect: a resize inside one column count costs
nothing, and crossing a count costs only the children that change `Row`.
The cell key is the child's index, so it does not preserve identity across
a reorder of `children` — measured, `[a,b,c]` → `[c,b,a]` remounts `a` and
`c` with or without it.

The per-class form is ordinary: it reads the class aspect, so a resize
inside one class rebuilds nothing.

`.extent` needs the real width, which is where 2.0 already got burned.
`ConstraintScope` originally built its child inside the `LayoutBuilder`
callback, handed `Element.updateChild` a new instance on every constraint
change, and force-rebuilt the whole subtree — 20 rebuilds across 20
within-class resizes, identical whether the subtree read anything at all.
`.extent` must not repeat it:

- `children` are constructed by the caller, above the `LayoutBuilder`, and
  passed down as the same instances. Dragging the window edge re-runs the
  layout callback but rebuilds none of them.
- The arrangement widget is rebuilt per layout, which is cheap — it
  allocates `Row`s around children that already exist — but **no child
  widget is rebuilt** unless the caller rebuilds it.

The test that matters mirrors `constraint_scope_rebuild_test.dart`: a child
that counts its own builds is laid out at twenty widths within one column
count and must report one build. Per the measurement rule already recorded
in `test/responsive/rebuild_harness.dart`, the counted widget has to be the
**same instance across frames**, so the harness pumps once and resizes,
never `pumpWidget` per frame.

### Layout mechanics

- Columns are equal width: each cell is an `Expanded` inside a `Row`.
- Rows are stacked in a `Column`, `spacing` between columns and
  `runSpacing` between rows (defaulting to `spacing`).
- A partly filled last row is padded with empty `Expanded`s, so three
  items in a four-column grid keep their width instead of stretching to
  fill. This is the behaviour `Wrap` does not give and the reason this is
  not just `Wrap`.
- Rows size to their tallest child. Equalising heights across *all* rows
  is not attempted; `childAspectRatio` is not offered. Both are available
  by sizing the children, and guessing at them here would make the widget
  opinionated about content it cannot see.

### Node cost

The package documents a measured node cost for every wrapper and pins it in
`test/styling/node_cost_test.dart`, with a README guard added this week.
This widget must do the same. Expected, to be confirmed by measurement
rather than asserted here:

```
1 Column + ceil(children.length / columns) Rows + 1 Expanded per cell
```

`.extent` adds a `LayoutBuilder`. If the measurement disagrees with that
line, the measurement wins and the line changes — that is the rule that
caught `.box` being 4 nodes rather than 2.

### Asserts

- `minItemWidth` finite and greater than zero. An infinite or zero width
  makes the column count meaningless; the existing threshold assert in
  `WindowSizeBreakpoints.resolve` is the precedent.
- `spacing` and `runSpacing` finite and non-negative.
- Per-class counts, where supplied, at least 1.
- Empty `children` renders `SizedBox.shrink()` rather than asserting. An
  empty list is a normal state for a grid fed from a future.

---

## `TwoPane`

```dart
TwoPane(
  start: const ConversationList(),
  end: const MessageThread(),
  from: WindowSize.expanded,   // default
  startFlex: 2,
  endFlex: 3,
  gap: 16,
)
```

- At `from` or wider: a `Row` of two `Expanded`s with `gap` between them.
- Narrower: a `Column` of the same two children, `gap` between them.

Depends on `context.windowSize` only, so it rebuilds once per crossing.

### Why this is not just `Responsive.widget`

It is close, and the documentation should admit that. Written out by hand
the same thing is six lines, and it repeats the flex values and the gap in
two places where they can drift apart. The argument for the widget is the
same one the README already makes for `.box`: one call site holding one
decision, with the Material 3 breakpoint as the default rather than a
number each caller picks. If that argument does not survive review, the
honest outcome is to ship `ResponsiveGrid` alone and document the
`Responsive.widget` recipe for panes.

### Why it stacks rather than hides

Hiding `end` below the breakpoint would make the widget silently drop
content, and recovering it needs navigation state — which is out of scope
and would turn a layout widget into a router. Stacking is a layout
transformation with no hidden state and nothing to recover.

---

## Both widgets inside `ConstraintScope`

Neither widget needs to know `ConstraintScope` exists. Both read
`context.windowSize`, and inside a scope that is the slot's class rather
than the window's, so a `TwoPane` in a 400dp panel stacks on a 1600dp
window without being told to. `.extent` does not even need the scope,
since its constraints already are the slot.

This is free, and it should be a test rather than a claim, because "free"
is exactly the kind of thing that stops being true silently.

---

## Testing

Following the conventions already in `test/`:

1. **Column count**, per class and per width, including the boundaries
   either side of each threshold.
2. **Rebuild counts** — the twenty-resize test described above, with the
   same-instance discipline.
3. **Node cost**, pinned like every other wrapper.
4. **Slot resolution** — both widgets inside a `ConstraintScope`, resolving
   against the slot.
5. **Edge cases** — empty children, a single child, a last row shorter
   than the column count, and every assert.
6. **Real font** — any test that measures a width loads SDK Roboto in
   `setUpAll`, never per test. The default test font draws every glyph as
   a full-em square and roughly doubles string width; that artifact has
   already produced two false bug reports in this project.

---

## Documentation

- A section in the docs site under **반응형 / Responsive**, with a live
  demo that reflows as the reader drags the window — the site's existing
  pattern, in all six languages.
- README: rows in the Core APIs table, and the node cost in the
  Trade-offs bullets, which the README guard will then check.
- CHANGELOG: a 2.1.0 entry.

---

## Decisions that were left open

Recorded here with the alternative, because each was settled on a
recommendation rather than argued out, and a later reader should be able to
reopen one without reconstructing the reasoning.

1. **`TwoPane` as a name.** `dual_screen` 1.0.4 exports a class called
   `TwoPane` — checked against its published API index, and its own
   pubspec description names the widget — so anyone depending on both gets
   a collision they resolve with an import prefix.
   `ResponsivePanes` or `PaneLayout` avoid it and read worse.
   **Settled: `TwoPane`.** The collision resolves with an import prefix,
   and the name is the one people search for. It is a one-way door once
   published, so if it is going to be reopened it has to be before 2.1.0
   ships.
2. **Whether `TwoPane` earns its place at all**, given how close it is to
   `Responsive.widget`. **Settled: it ships.** The case is the one the
   README already makes for `.box` — one call site holding one decision,
   with the Material 3 breakpoint as a default rather than a number each
   caller picks. The weakness is real and the documentation says so rather
   than hiding it.
3. **Both grid constructors, or only `.extent`.** Shipping one is a
   smaller surface and a clearer recommendation. **Settled: both.** The
   layout is shared, so the second constructor costs one factory and a
   handful of tests, and the two answer genuinely different questions —
   "cards no narrower than 280" against "exactly two columns on a tablet".

---

## Not in this design, but raised in the same analysis

Recorded so they are not lost. Each would be its own spec.

- **Text chain completion** — `maxLines`, `overflow`, `textAlign`,
  `softWrap`. The strongest evidence of the four: our own documentation
  site drops out of the DSL into raw `Text` three times
  (`website/lib/main.dart:709-710`, `website/lib/doc_widgets.dart:134`)
  because the chain cannot express them. Cheap, additive, zero nodes.
- **`dart fix` migration data** — `lib/fix_data/*.yaml` so `dart fix
  --apply` performs the 1.x → 2.0 renames. Confirmed workable against
  `material_ui`'s own fix data, which rewrites references to elements that
  no longer exist. Covers the mechanical subset only; `size.isTablet` →
  `atLeast(medium) && atMost(expanded)` is an expression change that
  data-driven fixes cannot express.
- **Docs site deep links and search** — the site has no routing at all, so
  the URL never changes and no section can be bookmarked, shared or
  reached with the back button.
