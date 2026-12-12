# Broadsheet — the design language

Broadsheet is the visual family that Yearly belongs to. This document says what makes an app a
member of the family, and where each app is free to be itself.

It is deliberately not a pixel spec. Yearly is one expression of Broadsheet, not the template every
app must copy. A habit tracker, a reading log and a trip planner should all feel like siblings of
Yearly without looking like Yearly with the labels changed.

**Files in this kit**

| File | What it is |
|---|---|
| `SPEC.md` | This document: the grammar. |
| `tokens.css` | Colour, type, shape, elevation and motion tokens. Load first. |
| `broadsheet.css` | Base styles and default component recipes. Load second. |
| `specimen.html` | Every component on one page. Open it to see the family. |
| `starter.html` | A minimal app shell to start from. |

---

## 0. The idea in one paragraph

Editorial calm, like a well-set almanac. Content sits directly on warm paper, separated by hairline
rules and whitespace rather than boxed in cards. A serif carries the few numbers that matter, a
monospace carries every other figure and label, and a plain grotesk carries the UI and the prose.
One accent colour, used sparingly. Colour is information, never decoration, so a screen with
nothing to report is almost entirely ink on paper.

---

## How to read the rest: three tiers

Every rule below sits in one of three tiers. Tag decisions the same way when you extend the system.

| Tier | Meaning | Breaking it |
|---|---|---|
| **Fixed** | The family DNA. Change it and the app leaves the family. | Don't. If an app truly needs to, that is a conversation with the owner, not a judgement call. |
| **Default** | The tested starting point. Most apps keep it. | Fine when the app has a reason. Say the reason in a code comment. |
| **Yours** | Deliberately left open. Each app decides. | Not a break. Make it fit the app's job. |

---

## 1. Colour

### 1.1 Surfaces and ink — Fixed

| Token | Value | Role |
|---|---|---|
| `--paper` | `#F4F1E8` | The page. Warm, never pure white. |
| `--paper-tint` | `#EFEBE0` | Subtly sunk areas: a segmented-control track, a hovered menu row. Rare. |
| `--ink` | `#221F19` | Text and display numbers. Never `#000`. |
| `--ink-2` | `#5B5547` | Secondary text. |
| `--muted` | `#8D846F` | Eyebrows, meta, axis labels, inactive nav. |
| `--hair` | `rgba(34,28,18,.13)` | Hairline rules and light borders. |
| `--hair-strong` | `rgba(34,28,18,.28)` | Emphasised rules, popover borders, grabbers. |

Paper, ink and hairlines are the family resemblance. Keep them exactly.

### 1.2 The accent — Fixed rule, Yours to pick

**One accent per app.** It marks interactive chrome: the active nav underline, the primary button,
links, focus rings, the "+" action, and the selected state of chips, tag pills and checkboxes
(inverted on a pill: accent fill, paper text). Plum `#6B3F5C` is the default and Yearly's accent.

An app may pick a different accent to tell it apart from its siblings, from this set of pigments.
Each sits in the same warm, low-chroma, ink-like register:

| Name | Value | Feels like |
|---|---|---|
| Plum (default) — Yearly | `#6B3F5C` | Quiet, personal. |
| Oxblood | `#8E3B33` | Deeper, more formal. |
| Ochre | `#8A5E1C` | Warm and bookish. |
| Moss | `#4E6B45` | Calm, natural. |
| Prussian | `#2F4F6B` | Cool and precise. |

Oxblood sits close to `--alert`. An app that chooses it should check that an issue still stands out.

Set it with `:root { --accent: #2F4F6B; }` after `tokens.css`. A new accent outside this set is
fine if it passes the same test: readable as text on paper (aim for 4.5:1), muted enough to sit
next to ink, never neon, and clearly different from the state colours in §1.3.

**Life — Fixed.** Besides tappable chrome and the selected state, the accent may mark one key
figure or data series per view: a progress fill, a primary series, a key figure. It never marks a
state (good, watch, issue).

**Per-device accent — Default.** An app may let the user pick the accent per device, from a short
list that stays clear of the state colours. Override `--accent` on `<html>` with
`document.documentElement.style.setProperty('--accent', hex)`, save the choice in `localStorage`,
and apply it before first render. Every other accent token must derive from `--accent` so it
follows. Yearly offers plum, petrol `#2D5F64`, indigo `#3E4A78`, ink `#221F19` and moss `#4F6B3A`.

### 1.3 State colours — Fixed

| Token | Value | Use |
|---|---|---|
| `--good` | sage `#5E7C54` | Under target, done, healthy. |
| `--watch` | amber `#C0852B` | Worth a look. |
| `--alert` | terracotta `#BE4A30` | An actual issue the user should act on. |

**Colour means something happened.** State colours appear only as small marks: a 7px dot, a delta
figure, a single word. They never fill a card, flood a hero number, or tint a background.

**Red is reserved for issues.** A number that is merely high, or a chart line, stays ink. If every
screen shows terracotta, it stops meaning anything. Terracotta `#BE4A30` is the issue colour and
nothing else: it is never an accent, and `--alert` must always differ from `--accent`. It is the
same across the whole family.

### 1.4 Data colour — Default

Charts draw in ink and its tints first (`--data-1` to `--data-faint`). A forecast is a dashed
muted terracotta (`--data-3`). Reference lines are `--data-ref`, dashed.

When a chart genuinely needs categorical colour, use the earth-tone set `--cat-1` to `--cat-6`, in
order, and use the fewest that work. They are tuned to sit quietly on paper. (`--cat-4` and
`--cat-5` are new in this kit and not yet used in Yearly.)

**Category identity colours.** A category that needs its own colour (§3.4) gets an identity colour,
a separate set from `--cat-1` to `--cat-6`. Rules:

- Mid-saturation, never neon.
- The set is spread around the colour wheel. No hue is used more than twice, and a shared hue is
  split by lightness.
- No category colour equals a state colour or a sanctioned accent.

Yearly's sixteen, as the reference:

| Category | Value | Category | Value |
|---|---|---|---|
| Food Shopping | `#4E9A3E` | Taxes & Fees | `#66625A` |
| Eating Out | `#E0823A` | Stays & Travel | `#3F4FB0` |
| Goods | `#C9487E` | Leisure | `#8A62D6` |
| Fitness | `#A3B02C` | Childcare & School | `#3FB397` |
| Health | `#1F7F86` | Giving | `#E8899F` |
| Personal Care | `#C266C9` | Pets | `#B58B57` |
| Bills | `#DDA81E` | Other | `#A39E93` |
| Home | `#8A5A38` | Transport | `#1D8FC4` |

---

## 2. Typography — Fixed

Three families, each with one job. This is the most recognisable part of the family.

| Family | Token | Job |
|---|---|---|
| **Newsreader** (serif) | `--serif` | The hero number, section headings, the wordmark. The few things that matter. |
| **JetBrains Mono** (mono) | `--mono` | **Every other figure**, plus eyebrows, labels, meta, axis ticks, nav labels. |
| **Hanken Grotesk** (sans) | `--sans` | UI controls and body prose. |

Load them from Google Fonts or self-host them:

```html
<link rel="preconnect" href="https://fonts.googleapis.com" />
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Hanken+Grotesk:wght@400;500;600;700&family=JetBrains+Mono:wght@400;500;700&family=Newsreader:opsz,wght@6..72,300;6..72,400;6..72,500&display=swap" />
```

**The rule that makes it cohere: figures are never set in the sans.** The hero number is serif.
Every other number, including ones inside a sentence, is mono. `--sans` is a composite whose first
face, `'Broadsheet Figures'` (defined in `tokens.css`), is JetBrains Mono restricted to digits, `%`,
`+`, `€` and `−`. So every figure in sans text renders mono without a wrapper. Commas and periods
stay sans, because in prose they are punctuation. Wrap figures in `<span class="num">` where you
want the full mono treatment (weight, alignment). The serif is for hero numbers only: never add the
figures face to `--serif`. A fourth font is a family break.

### Type scale — Default

| Element | Setting |
|---|---|
| Hero number (`.display`) | serif 300 · 76px · line-height .98 · −0.03em |
| Smaller hero (`.display-sm`) | serif 300 · 52px |
| Section heading (`.section-h h2`) | serif 500 · 23px, over a 1.5px ink rule |
| Wordmark | serif 500 · 21px · −0.01em |
| Eyebrow (`.eyebrow`) | mono 400 · 11.5px · 0.2em · uppercase · muted |
| Compact eyebrow (`.eyebrow-sm`) | mono 400 · 11px · 0.16em · uppercase · muted. For two-column cells and group labels, where the full eyebrow is too wide. |
| Body / list text | sans 15px · line-height 1.5 |
| Lede under the hero | sans 15px · ink-2 |
| Meta, sub-labels | mono 11–12px · muted |
| Field labels | mono 11px · 0.12em · uppercase · muted |

Use `text-wrap: pretty` on paragraphs and `balance` on headings.

---

## 3. Structure and components

### 3.1 Hairlines over cards — Fixed

Group things with whitespace and 1px `--hair` rules. Lists are rows with a bottom hairline, not
stacks of cards. A section starts with a serif heading over a 1.5px ink rule.

A `.panel` exists for the rare case where one thing must lift off the page (a modal-like summary, a
standalone form on desktop). If a screen has more than one or two, it has drifted out of the family.

### 3.2 Navigation has three tiers, three shapes — Fixed

You can tell how deep a control is from its shape, before reading it.

1. **Primary — the pill `.seg`.** The screen's top-level switch. One pill group per screen at most.
2. **Secondary and below — `.subtabs`.** Text links on a hairline, accent underline when active.
   Deeper tiers reuse this shape.
3. **Per-view settings** (which series a chart shows, sort order) — behind a single icon button
   that opens a `.pop` menu. Never a visible row of toggle chips competing with the tabs.

Never a pill group under a pill group.

A zoom slider between two granularities of one list (Yearly's Category | Subcategory) is an allowed
fourth control shape. Use it only for that purpose.

App-level navigation (between screens) is the app's choice: a bottom `.nav`, a top bar, or none.
If it's a bottom nav, the default is mono labels with an accent underline and an outlined `.fab`
"+" in the centre, rather than a filled floating blob.

### 3.3 Components — Default

`broadsheet.css` gives a working recipe for each. Use them as they are, restyle them within the
Fixed rules, or build your own.

| Component | Class | Notes |
|---|---|---|
| Hero | `.eyebrow` + `.display` + `.lede` | No box around it. The number is ink in every state; a small mono delta carries over/under in a state colour. |
| Pace rule | `.pace` `.pace-fill` `.pace-mark` | 3px track, a fill, a tick for "expected by now". |
| List row | `.list` `.row` | Title in sans 500, sub-line in mono muted, value in mono right-aligned. |
| Note | `.row.note` + `.dot` | A severity dot and one plain sentence. The dot is the only severity signal. |
| Grouped rows | `.group` `.group-head` | A mono caption and total over a strong hairline. |
| Fact list | `.facts` `.fact` | Label left, figure right. `.fact.total` adds the receipt total rule. |
| Stat grid | `.stats` `.stat` | Two columns of figures split by hairlines. |
| Disclosure | `.disclose` | Mono label + hairline filling the row. |
| Buttons | `.btn-primary` `.btn-secondary` `.btn-quiet` | Pill. Primary is accent-filled; there is usually only one per screen. |
| Chips | `.chip[aria-pressed]` | Pill, hairline border. Pressed inverts to the accent: accent fill, paper text. |
| Category tile | `.catgrid` `.cattile` | Set `--cat` inline. Faint wash and border of the category colour, line icon in it. Pressed gets an accent ring. See §3.4. |
| Tag | `.tag` | A passive mono label. Not clickable. |
| Fields | `.field` `.inp` | Transparent fill, hairline border, accent focus. Labels mono uppercase. Numeric inputs add `.num`. |
| Switch | `.switch` | Ink when on. Never green. |
| Info dot | `.info-dot` | A serif italic "i" in a thin ring; opens a `.pop` explanation. |
| Bottom sheet | `.scrim` `.sheet` `.grabber` | Paper, 28px top radius, soft warm scrim. |
| Toast | `.toast` | A paper pill with an optional `.btn-quiet` action (for undo). |

### 3.4 Category marks — Default

Show a category as a small coloured `.dot` beside its name, or a thin line icon stroked in the
category's own colour (§1.4). Never a filled, multicoloured icon chip.

In a category picker, the tile behind the icon takes a faint wash of that colour (16% into paper)
and a border of it (45% into the hairline). The picker shows every category at once in a fixed,
grouped order (Yearly: four labelled rows of four), so a category is found by position. No
frequency reordering, no "show all" expander. Reason: sixteen same-coloured ink icons could not be
told apart in under a second.

### 3.5 Iconography — Yours

Thin, rounded line icons in ink or muted (Lucide is a close match). No filled or multicolour icons,
no emoji.

---

## 4. Layout — Yours, within a few Defaults

- **Default:** mobile-first, a centred column up to `--col-w` (440px), `--gutter` 26px, sections
  `--gap-section` 30px apart.
- **Yours:** screen structure, information density, how many sections, what the hero is (a number, a
  word, a date, or no hero at all), whether there's a desktop layout and what it looks like.
- An app that isn't about numbers can let the serif carry headings and a quote or title instead of
  a figure. The type roles still hold for whatever figures do appear.

---

## 5. Charts — Default

- Ink first. Colour only when a series needs telling apart (§1.4).
- Hairline horizontal grid only (`--data-grid`); no vertical grid. Mono 10px tick labels in
  `--data-axis`. Hide the y-axis line and tick marks.
- Actual data: a solid ink line, optionally with a faint ink area gradient below. Forecast: dashed
  `6 5`. Reference lines: dashed `4 4`, unlabelled.
- **No always-open legend.** A chart's key lives in its ⓘ info tooltip (`.info-dot` opening a
  `.pop`), with swatches.
- **On-plot value labels are allowed:** the value a reference line or a series end marks. No other
  text on the plot area beyond the axes.
- Any chart library, or hand-rolled SVG. That choice is yours.

---

## 6. Motion — Default

- One vocabulary, read from the `--mo-*` tokens: content rises 6px and fades in on screen open
  (`.mo-enter` + `.mo-rise` / `.mo-seq`), lines draw on (`.mo-draw`), sheets slide.
- Calm and short. Nothing bounces, nothing loops, nothing animates while the user is reading.
- Always off under `prefers-reduced-motion` (the base CSS does this for you).
- Use fill mode `backwards`, never `both`: a held transform traps any `position: fixed` child.

---

## 7. Voice — Fixed

- Plain sentences, sentence case. Quiet confidence; describe, don't judge.
- No verdict adjectives ("great job", "terrible"). Say what happened and what it means.
- No emoji, anywhere.
- Figures in sentences are mono (`<span class="num">`).

---

## 8. Theme — Fixed for now

Broadsheet is a light, paper theme. There is no dark variant yet. Don't invent one per app: if an
app needs dark mode, design it once here so the whole family shares it.

---

## 9. Checklist — is it in the family?

- [ ] Paper background, ink text, no pure white or pure black.
- [ ] Three fonts in their roles; every figure is mono except the hero number (`--sans` leads with the figures face).
- [ ] Hairlines and whitespace do the grouping; at most one or two panels on any screen.
- [ ] One accent, from the set or passing its test; it marks tappable chrome, the selected state, and at most one key figure or series per view.
- [ ] State colours only as dots, deltas or single words; terracotta (`--alert`) only for real issues, never the accent.
- [ ] Categories are dots or line icons in their own colour; no always-open chart legends.
- [ ] Navigation tiers keep their shapes: pills on top, sub-tabs below, settings behind an icon.
- [ ] No emoji, no filled icon tiles, no heavy shadows, no gradient backgrounds.
- [ ] Motion is calm and disabled under reduced motion.

Everything else is the app's to decide.
