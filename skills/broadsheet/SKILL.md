---
name: broadsheet
description: Build or restyle an app in the Broadsheet design language — the warm-paper, hairline, three-font editorial look of Yearly. Use when the user types /broadsheet, says "use Broadsheet", "use broadsheet.zip", "same design as Yearly", "in the Yearly style", or asks for a new app in the same family as Yearly.
version: 1.0.0
---

# Broadsheet

Broadsheet is the design family Yearly belongs to. This skill makes a new app (or restyles an
existing one) so it is recognisably a sibling of Yearly without being a copy of it.

## The kit (in this skill's folder)

| File | Use |
|---|---|
| `SPEC.md` | The grammar. **Read it in full before designing anything.** |
| `tokens.css` | Tokens. Copy into the project verbatim. |
| `broadsheet.css` | Base styles and default component recipes. Copy into the project verbatim. |
| `starter.html` | A minimal shell for a plain HTML app. |
| `specimen.html` | Every component on one page. Open it to see what the family looks like. |

## The one idea to hold

SPEC.md tags every rule **Fixed**, **Default** or **Yours**.

- **Fixed** is the family resemblance: paper and ink, hairlines over cards, three fonts in their
  roles (every figure mono except the hero), one accent, state colour only as small marks, the three
  navigation shapes, the voice. Never break these silently.
- **Default** is a tested starting point. Keep it unless the app has a reason, and leave a one-line
  comment where you deviate.
- **Yours** is where this app should differ from Yearly: what the screens are, what the hero is,
  density, layout, desktop, iconography, which accent from the sanctioned set.

**Do not reproduce Yearly's screens.** Design for the new app's own job, in Broadsheet's grammar.
Yearly-specific ideas (projection heroes, callout feeds, spend bars) belong only where the new app
genuinely has the same need.

## Steps — new app

1. **Ask the user, in one message** (skip anything they already said):
   - App name, and what it's for in a sentence.
   - Stack: plain HTML/JS (default), or a framework they name.
   - Accent: plum (default, Yearly's), or one of oxblood, ochre, moss, prussian. Suggest a
     non-plum accent if the app sits next to Yearly on the same phone, so they're easy to tell
     apart. Terracotta is never an accent: it is `--alert`, the issue colour.
2. **Read** `SPEC.md`, `tokens.css` and `broadsheet.css` from this skill's folder.
3. **Copy** `tokens.css` and `broadsheet.css` into the project unchanged (Write tool, full content).
   The project owns its copy from then on; app-specific styles go in a separate file or block, so a
   later kit update can be dropped in over the two kit files.
4. **Set the accent** in the app's own CSS: `:root { --accent: #…; }`.
5. **Start from `starter.html`** for a plain HTML app. For a framework, carry over its `<head>`
   (fonts, both stylesheets) and its shell markup (`.app`, `.topbar`, `.screen`).
6. **Design the screens** for the app's purpose. Reach for the kit's classes first; write new
   components when the app needs them, in the same grammar.
7. **Check against SPEC.md §9** (the family checklist) before calling it done, and say which
   Defaults you departed from and why.

## Steps — restyling an existing app

1. Read `SPEC.md`. Read the app's current styles to find where its tokens live.
2. Replace its tokens with `tokens.css` (map names, don't duplicate values).
3. Restyle components to the Fixed rules first (type roles, hairlines, colour discipline), then the
   Defaults. Visual layer only: don't change logic, data or routes.
4. Run the SPEC.md §9 checklist and report gaps in one list.

## If the kit doesn't cover something

- A component the kit lacks: build it in the grammar and tell the user it could be promoted into
  the kit.
- A real need to break a Fixed rule (dark mode, a fourth font, a second accent): stop and ask. The
  answer belongs in the kit, so every app in the family gets it.
