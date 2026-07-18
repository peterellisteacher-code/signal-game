# SIGNAL

A Year 11 Philosophy learning game about **logical fallacies** and **cognitive biases**, built in Godot 4.7.

Students evaluate arguments in a signal-analysis interface: first deliver a **verdict** (does the reasoning hold, or is it corrupted?), then **locate the exact point** where a fallacious argument breaks. Interleaved **bias calibration** interludes train prediction and judgement against confirmation bias, anchoring, the availability heuristic, framing, the halo effect, and the Dunning–Kruger effect.

- **12 arguments per run**, drawn from a bank of 48 (12 distinct fallacies × examples + sound-reasoning cases).
- **Three interaction shapes** — exchanges between two speakers, single claims, and chains of reasoning — so the analytical task varies.
- **No timer, no lives, no game over.** Non-punitive by design; a three-tier Socratic nudge system guides without giving the answer away.
- **Accessible** — text scaling (100/115/130%), reduced-motion mode, high-contrast mode, keyboard navigation, and no colour-only meaning.

## The 12 fallacies
Ad hominem · Appeal to popularity · Circular reasoning · Equivocation · False cause · False dichotomy · Hasty generalisation · Loaded question · Red herring · Slippery slope · Straw man · Tu quoque

## The 6 biases
Confirmation bias · Anchoring · Availability heuristic · Framing effect · Halo effect · Dunning–Kruger effect

## Play in the browser
The live build is deployed on Netlify (URL added after first deploy).

## Run from source
1. Install [Godot 4.7](https://godotengine.org/) (stable).
2. Open the project (`project.godot`) in the Godot editor and press **Play**.

## Build the web export
```
godot --headless --path . --export-release "Web"
```
Output lands in `build/web/`. Deploy that directory to any static host.

## Tests
GDScript contract tests live in `tests/*_contract.gd` (run headless via `godot --headless --script res://tests/<name>.gd`); content/audio/input validators are the `tests/validate_*.py` scripts.
