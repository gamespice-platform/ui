<p align="right"><a href="README.md">← Back to docs</a></p>

# GSLoadoutBar: slots and layouts

**Slot API** (`set_slots`; the inventory and healing work plugs in through it). Each slot is a Dictionary:
```
{
    "key": "1",                 # the key cap (String); "" for none
    "icon": Texture2D,          # exactly one picture; null draws the glyph, else the slot's name
    "glyph": &"medkit",         # optional drawn picture for a slot with no model (&"medkit", &"pills"; GSLoadoutGlyphs)
    "name": "AK",               # shown only when there is neither icon nor glyph
    "text": "30 / 120",         # the small line under the icon (ammo, count); "" for none
    "selected": true,           # in hand
    "low": false,               # the line in the low colour
    "empty": false,             # nothing there: drawn faint (a vacant slot, a used-up kit)
    "accent": Color(...),       # optional: the selected edge's colour (a medkit may be green)
    "fill": 0.4,                # optional 0..1: a progress bar along the slot's foot (hold E to heal); it replaces the text line
}
```
Weapons first, then whatever else the host appends: the row grows to the left and stays anchored at the right. `set_weight` feeds the bar above it, on its own backing plate; `clear_weight` hides it. While any slot has a `fill` above zero only that slot is accented: the others draw a plain edge.

**Layouts** (`set_layout`). `Layout.ROW` is the above. `Layout.STACK` is a column down the right edge, one plate per slot (the key cap at the plate's right, the picture left of it, the selected slot's larger), the bottom slot's centre `stack_foot` up from the bottom and the plates `stack_pitch` apart: a host that has to squeeze the column sets the pitch and hands in only the slots that fit. `Layout.BUTTONS` is a centred row of square buttons for abilities: the key under each, a cooldown darkening it from the top with the seconds left, an `active` gold edge and `pips` over it. A button's extra keys: `"left"` seconds of cooldown left, `"total"` its length, `"active"` bool, `"pips"` and `"pips_max"` ints.
