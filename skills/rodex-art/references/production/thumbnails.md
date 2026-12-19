# Game thumbnails and icons

Read this to make or edit a Roblox thumbnail, icon or update image with an image generator. It covers choosing a layout and finish, writing the brief, and checking the result at phone size. For what the picture should promise and how to test it, read [packaging and CTR](../../../rodex-design/references/growth/references/packaging-ctr.md).

If the project has its own thumbnail guide or reference pictures, follow those first and use this page for gaps.

The layouts and numbers come from a 2026-12-18 study of 53 landscape thumbnails and 3 icons from popular Roblox games. Those images belong to their developers and are not included. The pictures here were generated while testing this page. Evidence labels: (Docs) official documentation; (Measured) read from the studied images; (Generated) tried with an image generator. No click data was available, so nothing here shows that one style performs better.

![Launch layout in the sticker finish](images/thumbnails/launch-sticker.jpg)

## Workflow

1. **Say it in one line:** `<player> <does one action> to <one thing>, and the viewer feels <emotion>.` Two actions need two thumbnails. Show only what the game really has.
2. **Pick a layout** from the table below.
3. **Pick a finish.** `sticker` is the default. Change it when the user names a style or the mood needs it.
4. **Collect two or three reference images.** Use a picture of the avatar, one for the finish and one for the layout. A Studio capture of the game's own character is the best avatar picture. The bundled images below work for the finish and layout. Text-only briefs drifted to a generic glossy toy look (Generated).
5. **Write the brief** by joining one block from each section: frame, layout, player, face, finish, text and limits. Fill every `<slot>`.
6. **Generate** with the image tool the harness exposes. Codex has one built in. In Claude Code, use an installed image-generation skill. With no image tool, deliver the brief and say that no image was made. Save versions as `<name>-v1.png`, `<name>-v2.png`.
7. **Check.** Run the script below, then open both the full image and the check sheet and go through the review list.
8. **Fix one thing per edit** and name what must stay the same. For a wrong layout, change the brief and generate again. Stop after three tries at the same defect and show the best version.

```sh
python3 skills/rodex-art/scripts/thumbnail_check.py cake-throw-v1.png --layout launch
```

The script needs Pillow and numpy. It writes a 1920×1080 JPEG for upload and a sheet that shows the image at 160×90 beside the bundled examples. Uploading needs its own authorization.

## Size and safe area

A thumbnail should be 16:9 and ideally 1920×1080 pixels, under 3 MB (Docs). Keep essential text and subjects away from the bottom edge, which metadata such as the player count may cover (Docs). This page keeps the bottom 12% clear. Icons are square: ask for `square 1:1`, crop closer, and cut the scene to the target plus one action. The script exports 16:9 only.

## Choose a layout

| The game or idea | Layout |
| --- | --- |
| Throw, shoot, launch, feed | `launch` |
| Catch, tame, fish, pull | `tug-of-war` |
| Steal, escape, chase | `carry-chase` |
| Mine, chop, dig, hammer, do a job | `first-person` |
| Tycoon, simulator, beginner to expert | `before-after` |
| Item tiers and upgrades | `upgrade-ladder` |
| One pet, vehicle, weapon or boss | `hero-portrait` |
| Ride a pet or vehicle | `ride` |
| Hatch, open, uncover | `reveal` |
| Guarded treasure | `reward-foreground` |
| Craft, merge, fuse | `recipe` |
| Horror, survival at night | `horror` |
| Shop, role-play, holiday update | `cozy-scene` |
| Distance or zones | `biome-steps` |
| Obby, huge map | `world-vista` |
| Player versus player | `duel` |

## Frame

```text
Asset: Roblox game thumbnail, landscape 16:9. It must read in one glance at 160 pixels wide.
References: Image 1 sets the avatar's body and clothes only. Image 2 sets the finish. Image 3 sets the layout only. Do not copy their creatures, items, words, logos or exact composition.
```

## Layouts

Positions are percentages of the frame. `x` is the subject's center from the left. The numbers are close to the medians of the studied images (Measured).

### launch
The player fires or throws something at a target. Use for throw, shoot, launch and feed games.

```text
Scene: the player has just <thrown/fired> one <projectile> at <target>.
Player at lower left, x 20%, 40 to 70% of frame height, body leaning into the throw, arm fully extended.
Projectile alone in the open sky at x 45%, oversized, tilted along its path, with one short soft trail pointing back to the player.
Target at upper right, x 75%, 50 to 75% of frame height, leaping toward the player with its mouth open, a soft oval shadow on the ground below it.
Background: flat green baseplate to a straight horizon at 60% down, plain blue sky, at most two small clouds.
```

Mystery version: `Target is a solid black silhouette with a white outline and one large white question mark on its body.`

### tug-of-war
A tiny player strains against something huge. Use for catch, tame, fish and pull games.

```text
Scene: the player is being dragged by <giant target> on a <thick rope / fishing line>.
Target fills the frame from the center to the right edge, 85% of frame height and at least twice the player's height, its head closest to the camera, mouth open.
Player small at lower left, x 13%, 25 to 40% of frame height, leaning back with heels dug in or dragged flat on the ground.
The rope runs in one clear diagonal from the player's hands to the target and wraps it in chunky coils.
Background: simple green baseplate and pale blue sky with flat cloud shapes.
```

### carry-chase
The player runs off with a prize while its owner reacts. Use for steal and escape games.

```text
Scene: the player runs away holding <prize> while <owner> <chases / sleeps / wakes>.
Player large in the foreground at x <20 or 75>%, 60 to 85% of frame height, huge stride, face to the viewer, hugging the prize to the chest or holding it overhead.
Prize about a third of the player's height, or larger than the player for a joke about scale.
Owner on the opposite side, 60 to 80% of frame height, separated from the player by clear background.
Background: one ground color and one sky color.
```

### first-person
The viewer holds the tool. Use for mine, chop, dig, build and job games.

```text
Scene: first-person view of blocky Roblox hands using <tool> on <target>.
Tool and hand enter from the lower right corner and reach the center. The tool is the largest object, about 80% of frame height.
Target near the center, x 45%, 30 to 50% of frame height, the brightest and most saturated thing in the frame, shown at the moment of contact with <three to six chunky chips>.
Background: a plain repeating surface of <material> in a duller color than the target.
```

Add a separate reward at the right with a gap around it when the game has one.

### before-after
One wall of contrast between start and goal. Use for tycoons, simulators and progression.

```text
Scene: split screen with one thick white slanted divider at the middle, leaning slightly right.
Both halves use the same camera, horizon and object position.
Left half: <humble start>, small, plain, cool or dull colors.
Right half: <end goal>, the same kind of object, three times larger, saturated, with soft radial rays behind it.
```

### upgrade-ladder
Three steps of one item.

```text
Scene: three versions of <item> in a row from left to right, same angle, each about 40% larger than the last.
First is <worn and plain>, second is <material with one accent color>, third is <top tier with glow>.
One chunky red curved arrow with a white outline between each pair.
Background: dark, blurred and empty, with warm light behind the third item.
```

### hero-portrait
One subject sells the image. Use for pets, vehicles, weapons and updates.

```text
Scene: one <subject>, centered, 80 to 95% of frame height, facing the viewer at a slight angle, with one clear mood.
The face or signature part is the brightest area. Corners are darker and empty.
Background: soft out-of-focus <setting> with rays spreading from behind the subject.
```

### ride
The player sits on something big and friendly or fast.

```text
Scene: the player rides <mount>. The mount fills 95% of frame height across the whole width.
Player 35% of frame height, seated at x 52%, waving or grinning, clearly separated from the mount by outline and color.
Background: low green baseplate and open sky with nothing near the mount's head.
```

### reveal
A container opens and the surprise comes out. Use for hatch, crate and dig games.

```text
Scene: <container> has just split open and <surprise> bursts out between the two halves.
Surprise at x 70%, 80% of frame height, framed by the two shell pieces, with pale rays behind it.
Player at the left, x 25%, 85% of frame height, mouth open in shock, looking at the surprise.
```

### reward-foreground
The prize sits nearest the camera with danger behind it.

```text
Scene: <prize> in the bottom center, closest to the camera, 45% of frame height.
Player leans in behind it at the left with a sly grin. <Threat> stands at the right rear, 65% of frame height, not yet attacking.
```

### recipe
Two things make a third. Use for craft, merge and fusion games.

```text
Scene: <item A> plus <item B> equals <result>, left to right on one flat background color.
A and B are the same small size, 30% of frame height. The result is twice that size and clearly mixes features of both.
Thick plus and equals signs between them. Nothing else.
```

### horror
One thing is lit and one thing is wrong.

```text
Scene: <safe place the viewer is in> with <threat> standing just beyond the light.
Threat at the upper center, 65% of frame height, its head 20% of frame height and its body clearly visible as a dim <dark brown / cold gray> shape. Its <eyes / face> are the brightest part of it.
One strong light source: <headlights / campfire / torch>, lighting about a third of the frame. The corners fall to near black.
Player unaware or seen only as hands. No blood and no gore.
```

### cozy-scene
Characters and products in a warm place. Use for shops, role-play and seasonal updates.

```text
Scene: <mascot> behind or beside <product display>, calm and welcoming, eye-level camera.
Two or three large objects in the foreground, the rest of the room simple and slightly blurred.
```

### biome-steps
A side view of the journey. Use for distance and zone games.

```text
Scene: flat side view of five colored terrain blocks stepping across the frame, each a different biome with one or two props.
Player at the upper left on the first block, 28% of frame height. <Final goal> at the far right on the last block, 60% of frame height.
One thick <trail or arc> crosses the empty sky from the player to the goal.
```

### world-vista
The place is the hook. Use for obbies and exploration.

```text
Scene: very low camera behind a tiny player, 22% of frame height at the bottom center, looking up at <huge structure> that leaves the frame on two sides.
A readable path of <colored blocks> leads the eye from the player to the goal at the upper right.
```

### duel
Two fighters and empty space.

```text
Scene: over-the-shoulder view behind <opponent> at the right, 90% of frame height and cropped, facing a smaller player at x 25%, 45% of frame height.
Background is a pale, nearly empty gradient. Only the player has a saturated color.
```

## Players

| Player | Block |
| --- | --- |
| Bacon hair | `The genuine Roblox bacon hair avatar from Image 1: white blocky head, chunky orange-brown hair strands, open black short-sleeved jacket, blue shirt with a small black motorcycle print, bare white forearms, white C-shaped gripper hands, dark green patterned pants, white rounded shoes.` |
| Bacon girl, the female starter avatar | `The genuine Roblox avatar from Image 1: pale gray-white blocky head, chunky red-orange hair with a top bun and side curls, open blue denim jacket, yellow neckerchief, white striped shirt, maroon pants, black rounded shoes, pale C-shaped gripper hands.` |
| Noob | `The classic Roblox noob from Image 1: smooth rounded yellow head with no hair, plain blue block torso, one solid yellow block for each arm and one solid green block for each leg, with no hands, feet, elbows or knees. Every limb stays perfectly straight and swings only from the shoulder or hip.` |
| The game's own character | `The Roblox avatar from Image 1: <head, hair, clothes and shoes, with colors>.` |
| Plain figure | `A plain solid <red> blocky Roblox figure with no face or clothing, with a soft glow at its edge.` |
| Hands only | `Only blocky Roblox forearms and mitten hands are visible, in <skin and sleeve color>.` |

Keep the body build of the reference picture. R6 bodies, such as the noob, are six blocks with straight limbs. R15 bodies have jointed limbs, C-shaped gripper hands and separate rounded feet. On both, the head sits almost directly on the torso, there are no fingers, and a classic face is a flat drawing with no nose or ears.

## Faces

Faces are flat 2D black line drawings on the head, turned toward the viewer.

| Mood | Block |
| --- | --- |
| Smug | `half-lidded eyes, one raised eyebrow, wide toothy smirk` |
| Sneaky | `simple black oval eyes, slanted eyebrows, thin curved smile` |
| Angry | `slanted brown eyebrows, oval eyes, gritted teeth` |
| Shocked | `tall oval eyes, high curved eyebrows, small round open mouth` |
| Terrified | `round white eyes with tiny pupils, wide open red mouth` |
| Crying | `eyes squeezed shut, pale blue tear streams, gritted teeth` |
| Asleep | `two short closed-eye curves, small round open mouth` |
| Happy | `black oval eyes and a simple curved smile` |

## Finishes

| Finish | Bundled reference | Block |
| --- | --- | --- |
| `sticker` | [launch](images/thumbnails/launch-sticker.jpg), [carry-chase](images/thumbnails/carry-chase-sticker.jpg), [ride](images/thumbnails/ride-sticker.jpg) | `Finish: a real Roblox in-game render with bright even light, pasted onto the scene like a sticker. One clean solid white outline around each main subject, about 11 pixels wide at 1920 pixels, with no black line. Soft shading, simple surfaces, saturated color, thin pale speed rays only in the corners.` |
| `sticker-pop` | none | `Finish: a Roblox render with a thick black outline, then a thinner white outline outside it, around each main subject only.` |
| `toon-outline` | [first-person](images/thumbnails/first-person-toon-outline.jpg) | `Finish: studded Roblox toy models with one even black outline about 6 pixels wide at 1920 pixels around each object. Two-tone green checker baseplate with studs, smooth blue gradient sky, flat bright light.` |
| `studio-render` | a capture from the game | `Finish: looks like a Roblox Studio screenshot. Visible square studs, simple plastic materials, soft daylight shadows, a hairline white edge on the subject.` |
| `glossy-render` | [tug-of-war](images/thumbnails/tug-of-war-glossy-render.jpg) | `Finish: polished 3D Roblox render with glossy highlights, colored rim light and a glow on the key object only. Deep blue to light blue sky.` |
| `flat-vector` | [before-after](images/thumbnails/before-after-flat-vector.jpg) | `Finish: flat 2D vector cartoon. Thick even dark outlines, one shadow tone per color, no texture.` |
| `illustrated` | [reveal](images/thumbnails/reveal-illustrated.jpg) | `Finish: hand-painted cute cartoon illustration. Dark colored outlines, big sparkling eyes, pink cheeks, warm light from the prize, white four-point sparkles.` |
| `pixel` | none | `Finish: detailed pixel art with visible square pixels, thick dark outlines and neon edge light.` |
| `soft-scene` | none | `Finish: soft 3D toy scene with rounded shapes, matte surfaces, warm light and a gently blurred background.` |
| `dark-cinematic` | [horror](images/thumbnails/horror-dark-cinematic.jpg) | `Finish: dark cinematic Roblox render. Dark surroundings but every subject still readable at 160 pixels wide, one strong light source, a single cold or warm color, blocky low-poly shapes.` |

## Text

Half of the studied thumbnails have no words (Measured). Add them when a layout needs labels, when the game name must show, or when the user asks. Check the spelling letter by letter.

| Label | Block |
| --- | --- |
| Callout | `The word "<YOU!>" in heavy rounded white letters with a thick black outline, tilted slightly, with one red curved arrow with a white outline pointing at <subject>.` |
| Level tag | `Large rounded bold text "<LVL 1>" at the top center of the left half and "<LVL 99>" at the top center of the right half, thick black outline, 15 to 20% of frame height, not touching any object.` |
| Item tag | `Above the item: "<Name>" in white and "<Rarity>" below it in a left-to-right rainbow gradient, both rounded bold with a thick black outline.` |
| Key prompt | `At the upper left, a dark rounded button showing a white key "E" and the word "<VERB>".` |
| Alarm | `Two tilted red exclamation marks with black and white outlines above <subject>'s head.` |
| Sleep | `Three letters "Z" rising in size above <subject>.` |

Never invent prices, odds or income. Use a number only when the game shows it.

## Limits block

```text
Limits: exactly <count and name every subject>. Nothing else in the scene. Large simple shapes, few small details, and a clear gap of plain background around every subject. Keep the bottom 12% free of anything important. No <text / extra text>, logo, watermark or border.
```

## Worked brief

This made the launch picture at the top of the page. Its references were an avatar picture, a finish picture and a layout picture (Generated).

```text
Asset: Roblox game thumbnail, landscape 16:9. It must read in one glance at 160 pixels wide.
References: Image 1 sets the avatar's body and clothes only. Image 2 sets the finish. Image 3 sets the layout only. Do not copy their creatures, items, words, logos or exact composition.
Scene: the player has just thrown one pink frosted cake at a straw training dummy.
Player at lower left, x 20%, 65% of frame height, body leaning into the throw, arm fully extended.
Projectile alone in the open sky at x 48%, oversized, tilted along its path, with one short soft trail pointing back to the player.
Target at right, x 78%, 60% of frame height: one chunky straw dummy on a wooden post with a red and white bullseye on its chest, a soft oval shadow on the ground below it.
Background: flat green baseplate to a straight horizon at 60% down, plain blue sky, at most two small clouds.
Player: the genuine Roblox bacon hair avatar from Image 1: white blocky head, chunky orange-brown hair strands, open black short-sleeved jacket, blue shirt with a small black motorcycle print, bare white forearms, white C-shaped gripper hands, dark green patterned pants, white rounded shoes. Rendered like an in-game Roblox screenshot.
Face: flat 2D black line drawing on the head, turned toward the viewer: half-lidded eyes, one raised eyebrow, wide toothy smirk.
Finish: a real Roblox in-game render with bright even light, pasted onto the scene like a sticker. One clean solid white outline around each main subject, about 11 pixels wide at 1920 pixels, with no black line. Soft shading, simple surfaces, saturated color, thin pale speed rays only in the corners.
Limits: exactly one player, one cake and one dummy. Nothing else in the scene. Large simple shapes, few small details, and a clear gap of plain background around every subject. Keep the bottom 12% free of anything important. No text, logo, watermark or border.
```

## Review list

- A stranger could say what the player does after one look at the 160×90 tile.
- There are one to three main subjects with plain background between them.
- The avatar matches its reference: body build, hands, hair and clothes.
- The outline matches the finish.
- Nothing important sits in the shaded bottom strip.
- Words are spelled correctly and do not touch a subject.
- Nothing is copied from a reference: no creature, logo, name or exact scene.
- Everything shown exists in the game.
- The script prints `ok`, or each `OUTSIDE` has a reason. Busyness above about 38 usually means too much detail: remove objects, thin the outlines or flatten the background.

## What has been tested

Eight layout and finish pairs were generated on 2026-12-18. These are the pictures linked in the finish table. Seven matched their brief on the first try. The horror picture needed a second, because the first was too dark to read at phone size, and its recipe now asks for a visible body and stronger light. The ride picture used only this page and the bundled sticker pictures as references. Its saturation and brightness were `OUTSIDE` because one bright yellow mount fills the frame. The other eight layouts and the `sticker-pop`, `studio-render`, `pixel` and `soft-scene` finishes are described from the study and have not been generated.
