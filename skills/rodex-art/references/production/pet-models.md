# Pet models: voxel, stud box and faceted styles

Read this before modelling collectible pets for an animal-collecting game, or when matching the look of pets in that genre. It covers how to recognise the three construction styles the genre uses, their proportions and part recipes, the mutation and size-tier rules, and a Blender build that makes one pet per style from code. The style notes come from a 2026-12-13 study of three games, Catch and Tame, Throw Food For Animals and Snipe For Animals, read from five public videos, fan-wiki icons and the games' official thumbnails. No game files were opened. Build original pets in these styles. Do not copy a game's species designs, names or assets.

Evidence labels: (Blender) built and rendered by [`pet_build.py`](../../scripts/pet_build.py) in Blender 5.2.2; (Unverified) read from footage or icons; (Untested) Roblox steps that have not been run in Studio.

![Proof build: voxel horse, stud capybara, faceted shark and a mutation lineup](images/pet-build-styles.jpg)

## Pick the style first

The style decides the mesh, the texture and the budget.

| Style | Seen in | Geometry | Surface | Eyes | Proof pet (Blender) |
| --- | --- | --- | --- | --- | --- |
| Voxel stud art | Snipe For Animals; some Throw Food index pets | Unit cubes on a grid, hidden faces culled, one mesh | One inset-square tile per exposed face, colour per voxel from a palette atlas | Black and white voxel patches | `voxel_horse`: 382 voxels, 1 part, 1,076 triangles |
| Chunky stud boxes | Catch and Tame Common to Legendary | 8 to 20 bevelled boxes | One raised-stud tile at a fixed world-space density, tinted per part | Black rectangle on a raised plate | `stud_capybara`: 14 parts, 456 triangles |
| Faceted low poly | Catch and Tame Secret and Divine; Throw Food mecha tiers | Lofted 6 to 8 sided hulls, wedges, prisms, flat shading | Flat colour per part, accents in Neon, Glass or Fabric | Small square plates, often glowing | `faceted_shark`: 24 parts, 268 triangles |

Tell them apart in a screenshot (Unverified):

- **Bumps.** Voxel art has one square per cube face, so bumps count voxels. Stud boxes have a fixed bump grid that ignores part edges, about six bumps across a head face.
- **Silhouette.** Voxel outlines stair-step on every diagonal. Stud boxes are boxy with slightly rounded corners. Faceted pets have long straight diagonals and pointed tips.
- **Eyes.** Pixel patches, framed face plates, or small square plates.

A fourth, smaller group (starter birds and mammals in Throw Food) is low poly with flat shading plus a small painted texture for markings. It is the only group that needs a hand-painted texture (Unverified).

## Voxel stud art

**Proportions** (Unverified, from a common horse and index silhouettes):

- Build in 2-voxel limbs, 4-voxel trunk sections and 1-voxel features. Use single-voxel lines only for markings (blaze, mouth line), never for structure.
- The head is as wide as the body. The muzzle drops one voxel below the brow. The neck is short, one step up from the barrel.
- A horse is a 9 by 4 by 4 barrel, 2 by 2 legs 6 tall (1 hoof, 2 sock, 3 coat), a 5 by 4 by 4 head, 1-voxel ears and a stepped 2-wide tail. That comes to about 380 voxels.

**Build** (Blender, `horse_voxels`, `exposed_faces`, `build_voxel_mesh`):

1. Describe the pet as `{(x, y, z): colour}` filled by `box(...)` calls. Later boxes overwrite earlier ones, which is how markings are painted on.
2. Emit only faces whose neighbour voxel is empty (`exposed_faces`). Weld shared corners; UVs are per loop, so each face keeps its tile.
3. Texture with a palette atlas: 4 by 2 tiles of 64 px, each a flat colour with a recessed square outline (dark top and left, light bottom and right). Pad tile UVs by 0.004. Sample with `Closest` interpolation.
4. Flat shading. The proof uses 0.5 Blender units per voxel.

**Pitfalls.** Never make one Part per voxel: a horse would be 380 Parts and a large egg thousands. A pet that walks splits legs, head and tail into separate voxel meshes on the same grid, each pivoted at its joint.

## Chunky stud boxes

**Look** (Unverified): every part is a box or slightly tapered box with softened edges. The stud grid keeps one size on every part and every pet. One flat colour per part, with a darker or lighter part for snout, belly, mane and ears. Pattern animals (zebra, giraffe, tiger, cow) get markings as separately coloured blocks. Teeth and tusks are small white boxes; wings and fins are flat slabs.

**Proportions** (Unverified): the head is 40 to 60 % of body height and often as wide as the body. Legs are short, thick boxes, wider than deep. The proof capybara is a 2.6 by 1.6 by 1.4 body, a 1.3 by 1.3 by 1.15 head, a 0.55 by 1.05 by 0.7 snout, 0.5 by 0.45 by 0.6 legs and 0.25 by 0.3 by 0.22 ears.

**Build** (Blender, `stud_tile`, `chunky_box`, `box_uv_project`, `build_capybara`):

1. Make one 64 px greyscale stud tile (a raised square from 1/5 to 4/5 with a lit top-left bevel, shaded bottom-right bevel and a drop shadow), stored as Non-Color.
2. Each part is a cube scaled to size with a one-segment bevel (offset 0.03 to 0.12) and flat shading.
3. UV each face by planar projection along its dominant axis from world-space coordinates times a fixed density (4 tiles per unit). A per-part 0-to-1 unwrap gives a small ear as many studs as the body, which breaks the look.
4. Colour by multiplying the grey tile with a tint. One material per colour, all sharing the tile.
5. Eyes are two slabs with no stud texture: a white 0.34 by 0.06 by 0.42 plate and a black 0.18 by 0.05 by 0.28 pupil set 0.035 proud of it. Nose and mouth are thin dark slabs.

**Pitfalls.** Bevels above about 10 % of the smallest side make pillows. Flush eyes vanish under the studs, so eye plates must stand proud. Layered accents that share a plane flicker: offset them at least 0.02.

## Faceted low poly

**Recipes:**

- **Lofted hull** (Blender, `build_shark`). Define 4 to 8 stations along the body, each a half-width, half-height and centre height. Make an 8-sided ring per station, rotated half a step so a flat face points up, then bridge the rings, cap the tail and keep shading flat.
- **Open mouth** (Blender). Inset the front cap by about 0.18 and push the inner face back about 0.55 into a near-black throat.
- **Tooth ring** (Blender). 16 small triangular prisms around the rim, pointing inward and slightly back, white with a little emission so they read inside the dark mouth. For a menacing variant use Neon teeth.
- **Fins and wings** (Blender for fins). Draw the outline as a polygon and extrude to a constant thickness of 0.12 to 0.16. Keep broad parallel faces rather than tapered sections. Membrane wings are thin finger struts with flat membranes between them.
- **Segmented body** (Unverified). Repeat one box segment, each 0.9 times the previous, and stamp Neon diamond decals on the top faces.
- **Bone creature** (Unverified). Thin boxes and three-sided prisms only; the ribcage is a row of arched strut pairs.
- **Plush creature** (Unverified). Faceted shapes in Fabric, darker patches with stitched borders, crossed thin boxes as stitches, a short cylinder with four holes as a button eye.
- **Mecha creature** (Unverified). Panels with 0.05 gaps, Neon strips in the gaps, 12-sided gear discs at joints.

**Budget** (Unverified): large showcase pets look to be a few hundred to about 2,000 triangles. Check the current mesh import limit through research before relying on a number.

## Mutations and size tiers

The rule across all three games (Unverified): **a mutation changes material and colour only; the mesh is shared.** **A size tier is a uniform scale of the same model**, and the games tie income to size.

| Mutation | Look |
| --- | --- |
| Gold | Yellow, metallic |
| Albino | White or near white |
| Neon | Bright saturated glow |
| Glass, Diamond | See-through; Diamond is cyan with a glow |
| Emerald, Ruby | Gem-coloured versions of Diamond |
| Rainbow | Rainbow bands across the body, or per-voxel rainbow colours |
| Shiny | A glow overlay on the normal colours |

Size words seen: Big, Huge, Giant, Gigantic, Monstrous, Massive, Colossal, Titanic.

The proof lineup (Blender) shows one capybara mesh as Normal, Gold (metallic 0.85, roughness 0.3), Albino, Glass (alpha 0.45), Neon (emission 1.2) and Normal at 1.6 times scale, with object-level material slots so all six share one mesh.

In Roblox (Untested): Gold, Neon and Glass map to `Material` and `Color` on each MeshPart; size tiers map to `Model:ScaleTo`; Rainbow needs a texture or a colour-cycling script. Stud textures could be a baked MeshPart texture or a `Texture` with `StudsPerTileU`/`StudsPerTileV`, which must be rescaled with the model. Check each against the [platform map](../../../rodex-research/references/current-platform.md) before building.

## Blender to Roblox

What [`pet_build.py`](../../scripts/pet_build.py) does (Blender):

1. Builds every part from code, so a pet is reproducible and editable as numbers.
2. Keeps every polygon flat shaded.
3. Sets `material.diffuse_color` and the Principled Base Color to the same linear colour. Setting only `diffuse_color` exports grey FBX materials.
4. Writes byte textures as sRGB/255. Converting to linear first darkens colours twice.
5. Exports one FBX per pet (`apply_scale_options='FBX_SCALE_UNITS'`, embedded textures) and writes `stats.json` with triangles, parts, size and materials.
6. Renders the lineup with an orthographic camera sized to the row, so scaled pets are not cut off.

Run it from the repository root:

```bash
blender -b --factory-startup -P skills/rodex-art/scripts/pet_build.py -- /tmp/pet_build
```

Still to do in Studio (Untested): import each FBX with the 3D Importer and check scale, part split and colours; keep stud-box parts as separate MeshParts so each takes its own mutation material; group parts into a Model with a PrimaryPart at the feet centre; test each mutation as a material swap.

## Done checklist

- The silhouette reads at 64 px icon size next to the rest of the roster.
- Stud or voxel size matches the roster.
- Eyes follow the style's recipe and stand proud of the face.
- Every mutation is a material change only; the mesh is shared.
- Size tiers are a uniform scale of the base model.
- The triangle count is recorded.
- The FBX imports into Studio with correct size and colours.

## Sources

Videos studied on 2026-12-13: [NY7Rvb-biQc](https://www.youtube.com/watch?v=NY7Rvb-biQc) and [IFDT7fmd0j0](https://www.youtube.com/watch?v=IFDT7fmd0j0) (Catch and Tame), [9QxwFKo4glQ](https://www.youtube.com/watch?v=9QxwFKo4glQ) and [55cCOFQ6pzk](https://www.youtube.com/watch?v=55cCOFQ6pzk) (Throw Food For Animals), [0eXSX4g-yBc](https://www.youtube.com/watch?v=0eXSX4g-yBc) (Snipe For Animals). Icons from public fan wikis and the games' official thumbnails were viewed but are not included here.
