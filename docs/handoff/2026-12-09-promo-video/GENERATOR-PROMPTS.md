# Prompts for Pini's image and video generator (9.12.2026)

Use the generator for **plates** (mood footage with no app UI and no text). Do not ask it for a finished video: generators usually garble Hebrew text and invent app screens, and the video must show only the real app. The video builder composites the real screens and the Hebrew captions itself.

How to run: paste the STYLE block, then one scene. Ask for 2 takes per scene, vertical 9:16, the highest quality and resolution the tool offers (at least 1080x1920), 5 to 8 seconds, no audio needed. Name the files `P1-a`, `P1-b`, `P2-a`, ... and tell the manager which tool and model made them.

## STYLE (prefix for every scene)

```
Vertical 9:16, cinematic, natural alpine light, realistic snow and materials, shot on a modern cinema camera, shallow depth of field where it fits, smooth stabilised motion, rich but natural colour, highest quality. No text, no captions, no logos, no watermarks, no brand names, no readable signs. People only from behind or far away, never a clear face. No ski-resort branding.
```

## Scenes (video, 5 to 8 s each)

```
P1 DAWN. Slow aerial push-in over a high-altitude Caucasus ski resort at first light: wide snowy ridges, a few chairlift lines, a small village far below with a few warm lights, soft pink and gold alpenglow, calm and open.
```
```
P2 CHAIRLIFT. Over-the-shoulder shot of three friends on a chairlift in bright sun, the one in front holds a smartphone in a gloved hand and the others lean in to look. The phone screen is a perfectly flat, solid, bright green (#00FF00) rectangle with no content and no reflections, so it can be replaced later. Snowy slopes and blue sky behind, gentle handheld sway.
```
```
P3 PHONE IN SNOW. Close-up of a gloved hand holding a smartphone at arm's length in front of a snowy mountain panorama. The phone screen is a perfectly flat, solid, bright green (#00FF00) rectangle with no content and no reflections. Slow focus pull from the phone to the mountains.
```
```
P4 SKIER. A skier seen from behind carving a long turn on a wide, freshly groomed run, snow spray catching the sun, smooth tracking shot following at a distance, big Caucasus peaks and blue sky ahead.
```
```
P5 NIGHT VILLAGE. A ski village at dusk, warm lit windows, light snowfall, a glowing gondola station and softly lit lifts, slow dolly forward along a quiet snowy street, cosy and calm.
```
```
P6 SNOW WIPE. A heavy gust of white snow sweeping across the whole frame from left to right over a pure black background, thick particles and fine powder, about 3 seconds, high contrast, meant for screen-blend compositing as a transition. No scenery, only snow on black.
```
```
P7 SIGN. A wooden signpost with a blank blue arrow-shaped sign (no writing) covered with a thin layer of fresh snow, golden hour, blurred snowy mountains behind, a slow push-in, a few snowflakes drifting.
```

## Stills (images)

```
S1 POSTER. A vertical hero image: a skier far away on a vast snowy slope at golden hour, huge Caucasus peaks, a feeling of freedom and scale, plenty of empty space in the lower third. No text, no logos.
```
```
S2 SIGN. The same blank blue snowy signpost as P7, golden hour, shallow depth of field, very sharp snow detail. No text.
```

## Which plates each variation uses

- V-D (the straight ad): P1 as the opening, P7 as the end card.
- V-A (the group chat): P2 or P3 for the phone shot, P1 as the opening, P7 as the end.
- V-B (five questions, five seconds): P6 as the transitions, P3 for one beat.
- V-C (my day on the mountain): P1, P4, P5, P7.
- All three work without the plates; the plates only make them richer.

## Animating the screens (added 9.12.2026; image to video on the PICTURE of a screen, never on the UI)

Use these on the `picture-only.png` plates from `screens-pack`, not on whole screens (generators warp small Hebrew text and move lines). The camera must stay locked: the zoom is done afterwards in the video editor.

```
MOUNTAIN. Animate this image as a cinemagraph. The camera is completely locked: no zoom, no pan, no rotation, no change of perspective. Keep every ridge, painted run, lift line, building and shadow exactly where it is and exactly as it looks. Add only gentle ambient motion: a few thin clouds drifting slowly, a light drift of snowflakes in the air, soft shifting sunlight and moving cloud shadows on the snow, and three to five very small skiers carving slowly down the open slopes. Do not add text, dots, labels, trails or any new objects. 5 seconds, same aspect ratio as the input image, highest quality, a seamless loop if possible.
```
```
NIGHT VILLAGE. Animate this image as a cinemagraph. The camera is completely locked: no zoom, no pan, no change of perspective. Keep every building, road, lamp and lit window exactly where it is. Add only gentle ambient motion: soft falling snow, windows glowing with a barely visible flicker, a slow drift of haze, a faint twinkle on the lamps. Do not add text, people or any new objects. 5 seconds, same aspect ratio as the input image, highest quality, a seamless loop if possible.
```

Judge the result by freezing the first and last frame and comparing them to the input: if a run, a lift line or a roof moved, ask again with "keep everything except the clouds and the snow perfectly still". Return the file as `A1-mountain-a.mp4` and so on, with the tool and model name.
