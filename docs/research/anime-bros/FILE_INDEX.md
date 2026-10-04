# Complete original-file index

Audit baseline: **280 files / 13,042,713 bytes**, captured before creating this pack on 2026-10-03. The generated `production-guides/` files are excluded.

This index lists every original path, its broad role, byte size and the first 16 hexadecimal characters of its SHA-256. Detailed per-file inspection methods, decisions and limitations are in the linked group reviews. The hash prefix identifies the audited version; it is not a security certification or runtime test.

Text/source was read or fully parsed, with duplicate content reviewed through equality checks and complete changed hunks. JSON source strings were included; backups and experiments were not omitted. All 15 PNGs were visually inspected. The single binary place was structurally decoded and source-compared, with its rendering/property limitations described in the [binary review](V4_AND_BINARY_REVIEW.md).

The group reviews distinguish direct code observations, historical report claims, current static checks and transferable recommendations. They do not treat every file as Claude-authored or as current canonical runtime.

## Coverage map

| Original group | Files | Review owner/scope | Detailed review |
| --- | ---: | --- | --- |
| Root README | 1 | Coordinator: project identity and export limits | [Root and Version 4](V4_AND_BINARY_REVIEW.md) |
| claude-continuation | 86 | Foundation reviewer: 85 text files; coordinator: one binary place | [Continuation](CLAUDE_CONTINUATION_REVIEW.md), [binary](V4_AND_BINARY_REVIEW.md) |
| src | 16 | Revival/quality reviewer: revival final source mirror | [Revival and ultimates](REVIVAL_AND_ULTIMATES_REVIEW.md) |
| revival | 38 | Revival/quality reviewer: construction, snapshots, QA and nine captures | [Revival and ultimates](REVIVAL_AND_ULTIMATES_REVIEW.md) |
| ultimate-push | 25 | Revival/quality reviewer: feature integration and asset/QA records | [Revival and ultimates](REVIVAL_AND_ULTIMATES_REVIEW.md) |
| fluid-push | 82 | Motion/system reviewer: 77 text files and five captures | [Fluid push](FLUID_PUSH_REVIEW.md) |
| v4-adaptation | 32 | Coordinator: 31 text/data files and one capture | [Version 4](V4_AND_BINARY_REVIEW.md) |
| **Total** | **280** | All original files accounted for | |

Classification is descriptive: a builder can contain source strings, a validation record can contain limitations, and a runtime mirror can belong to an older pass. A file's name or extension does not establish authority or quality.

## Project root

Detailed review: [group review](V4_AND_BINARY_REVIEW.md).

| Original file | Classification | Bytes | SHA-256 prefix |
| --- | --- | ---: | --- |
| `projects/anime-bros/README.md` | Plan, report or provenance | 3217 | `3a88e388664dd7b6` |

## src

Detailed review: [group review](REVIVAL_AND_ULTIMATES_REVIEW.md).

| Original file | Classification | Bytes | SHA-256 prefix |
| --- | --- | ---: | --- |
| `projects/anime-bros/src/ReplicatedStorage/AnimeClash/CombatMath.luau` | Runtime/source mirror | 311 | `b22dd1626fbee563` |
| `projects/anime-bros/src/ReplicatedStorage/AnimeClash/MatchRules.luau` | Runtime/source mirror | 1368 | `c1cbd79cb29ab34e` |
| `projects/anime-bros/src/ReplicatedStorage/AnimeClash/MoveDefinitions.luau` | Runtime/source mirror | 6466 | `6f21c1b71a41afe2` |
| `projects/anime-bros/src/ReplicatedStorage/AnimeClash/MovementProfile.luau` | Runtime/source mirror | 1546 | `2373ba93894cbb5c` |
| `projects/anime-bros/src/ReplicatedStorage/AnimeClash/Roster.luau` | Runtime/source mirror | 1295 | `9803ff3dffb4bd5a` |
| `projects/anime-bros/src/ServerScriptService/AnimeClash/CombatService.luau` | Runtime/source mirror | 6479 | `6f04b6ff4af60304` |
| `projects/anime-bros/src/ServerScriptService/AnimeClash/Hitbox.luau` | Runtime/source mirror | 1052 | `48463b06bb4f3941` |
| `projects/anime-bros/src/ServerScriptService/AnimeClash/Main.luau` | Runtime/source mirror | 45 | `9eac060fb0fce848` |
| `projects/anime-bros/src/ServerScriptService/AnimeClash/MatchService.luau` | Runtime/source mirror | 14949 | `a41c4f4fab520a73` |
| `projects/anime-bros/src/StarterPlayer/StarterPlayerScripts/AnimeClash/Animation.luau` | Runtime/source mirror | 3958 | `ee451d5c4a8b146b` |
| `projects/anime-bros/src/StarterPlayer/StarterPlayerScripts/AnimeClash/Audio.luau` | Runtime/source mirror | 4387 | `1031752c0973720b` |
| `projects/anime-bros/src/StarterPlayer/StarterPlayerScripts/AnimeClash/CameraFit.luau` | Runtime/source mirror | 2854 | `04d4a1f459cf0bc3` |
| `projects/anime-bros/src/StarterPlayer/StarterPlayerScripts/AnimeClash/Effects.luau` | Runtime/source mirror | 20488 | `391a029621782de3` |
| `projects/anime-bros/src/StarterPlayer/StarterPlayerScripts/AnimeClash/Input.luau` | Runtime/source mirror | 6670 | `92d4efdb64ef1e07` |
| `projects/anime-bros/src/StarterPlayer/StarterPlayerScripts/AnimeClash/Main.luau` | Runtime/source mirror | 2488 | `dc017221d14ee8fe` |
| `projects/anime-bros/src/StarterPlayer/StarterPlayerScripts/AnimeClash/UI.luau` | Runtime/source mirror | 30399 | `410c5773b4847edc` |

## revival

Detailed review: [group review](REVIVAL_AND_ULTIMATES_REVIEW.md).

| Original file | Classification | Bytes | SHA-256 prefix |
| --- | --- | ---: | --- |
| `projects/anime-bros/revival/Audio.luau` | Runtime/source mirror | 4386 | `166b28370b2107f2` |
| `projects/anime-bros/revival/before-scripts.json` | Embedded source snapshot | 71989 | `c7a6610ddbac7ae9` |
| `projects/anime-bros/revival/combat/Animation.luau` | Runtime/source mirror | 3956 | `042db8313c46be52` |
| `projects/anime-bros/revival/combat/backups/Animation.luau` | Baseline/backup source | 2709 | `91ce2e1cdc297799` |
| `projects/anime-bros/revival/combat/backups/CombatService.luau` | Baseline/backup source | 6054 | `92c8cd6278b2b96b` |
| `projects/anime-bros/revival/combat/backups/Hitbox.luau` | Baseline/backup source | 1052 | `48463b06bb4f3941` |
| `projects/anime-bros/revival/combat/backups/Input.luau` | Baseline/backup source | 6670 | `cbbf204a840664ac` |
| `projects/anime-bros/revival/combat/backups/MatchService-before-AI.luau` | Baseline/backup source | 12698 | `a874d4fbcb081e4b` |
| `projects/anime-bros/revival/combat/BuildAnimations.luau` | Animation data/authoring | 9034 | `23f1f782b7ea866d` |
| `projects/anime-bros/revival/combat/CombatService.luau` | Runtime/source mirror | 6477 | `51655cfda10a9280` |
| `projects/anime-bros/revival/combat/MatchService.luau` | Runtime/source mirror | 14949 | `a41c4f4fab520a73` |
| `projects/anime-bros/revival/combat/MoveDefinitions.luau` | Runtime/source mirror | 6464 | `f80c41fe566de51e` |
| `projects/anime-bros/revival/combat/PROVENANCE.md` | Plan, report or provenance | 4514 | `f2d07ed9af71de9b` |
| `projects/anime-bros/revival/combat/REVIEW.md` | Plan, report or provenance | 1492 | `fdae13ed2bd31d7e` |
| `projects/anime-bros/revival/combat/TestAnimationClock.luau` | Test/inspection helper | 950 | `b979098fe42416aa` |
| `projects/anime-bros/revival/combat/TestBotPlan.luau` | Test/inspection helper | 2874 | `7f35d649d1aa25f2` |
| `projects/anime-bros/revival/combat/TestCombat.luau` | Test/inspection helper | 3843 | `177bfe75dfd7ab12` |
| `projects/anime-bros/revival/Effects.luau` | Runtime/source mirror | 20487 | `0d00142d4ced3e15` |
| `projects/anime-bros/revival/final-scripts.json` | Embedded source snapshot | 107722 | `c26126da012739a3` |
| `projects/anime-bros/revival/PLAN.md` | Plan, report or provenance | 2698 | `ca3f8c5ef8ea3977` |
| `projects/anime-bros/revival/QA-art.md` | Plan, report or provenance | 9957 | `4660cb59455fb32a` |
| `projects/anime-bros/revival/screenshots/gameplay.png` | Rendered capture | 282131 | `2342e910024867a6` |
| `projects/anime-bros/revival/screenshots/phone-gameplay-final.png` | Rendered capture | 171672 | `23d723c4f95e7bc5` |
| `projects/anime-bros/revival/screenshots/phone-selection.png` | Rendered capture | 159560 | `9ae3c24107ef079d` |
| `projects/anime-bros/revival/screenshots/purple-staged.png` | Rendered capture | 280398 | `1058fc1a69e4edef` |
| `projects/anime-bros/revival/screenshots/results-final.png` | Rendered capture | 176700 | `4596ae057f9d756b` |
| `projects/anime-bros/revival/screenshots/selection-final.png` | Rendered capture | 252147 | `6e6ce69c30347a16` |
| `projects/anime-bros/revival/screenshots/selection.png` | Rendered capture | 254372 | `a88ef1245382c90e` |
| `projects/anime-bros/revival/screenshots/title-final.png` | Rendered capture | 217879 | `b0bad5e58b979b1e` |
| `projects/anime-bros/revival/screenshots/title.png` | Rendered capture | 219476 | `20676a0358167208` |
| `projects/anime-bros/revival/StudioFixture.server.luau` | Build/import/adaptation recipe | 1671 | `3447c140ee7b99fa` |
| `projects/anime-bros/revival/toolbox-vfx-source-audit.json` | Asset/provenance data | 29801 | `6fa8e78c4f54e7c9` |
| `projects/anime-bros/revival/TOOLBOX.md` | Plan, report or provenance | 1594 | `fa9f136fb3e7d1b9` |
| `projects/anime-bros/revival/ui/UI.luau` | Runtime/source mirror | 30399 | `410c5773b4847edc` |
| `projects/anime-bros/revival/ui/UI.original.luau` | Baseline/backup source | 13800 | `e618aa5d42c97fc0` |
| `projects/anime-bros/revival/VALIDATION.md` | Plan, report or provenance | 5086 | `48e8f570e367f9ff` |
| `projects/anime-bros/revival/world/build-world.luau` | Build/import/adaptation recipe | 13599 | `e6dbd2d0fd578c4b` |
| `projects/anime-bros/revival/world/provenance.json` | Asset/provenance data | 4713 | `99a90caf9977e3b4` |

## claude-continuation

Detailed review: [text/source review](CLAUDE_CONTINUATION_REVIEW.md), plus [binary review](V4_AND_BINARY_REVIEW.md).

| Original file | Classification | Bytes | SHA-256 prefix |
| --- | --- | ---: | --- |
| `projects/anime-bros/claude-continuation/Anime Bros 100x cooler - R15.rbxl` | Saved binary place | 1719115 | `d1e6b86f88f11d92` |
| `projects/anime-bros/claude-continuation/before-scripts.json` | Embedded source snapshot | 422423 | `88cda76276fdf985` |
| `projects/anime-bros/claude-continuation/convert-animations.luau` | Build/import/adaptation recipe | 4777 | `9036e09fe220af06` |
| `projects/anime-bros/claude-continuation/convert-rigs.luau` | Build/import/adaptation recipe | 5097 | `b7daf1c04403dfd7` |
| `projects/anime-bros/claude-continuation/polish-effects.luau` | Build/import/adaptation recipe | 3047 | `f4faa8369c092d93` |
| `projects/anime-bros/claude-continuation/qa-multiplayer-client.luau` | Test/inspection helper | 1501 | `b283ee8a541ef9a0` |
| `projects/anime-bros/claude-continuation/qa-multiplayer-server.luau` | Test/inspection helper | 3196 | `eea3e4061d933bfe` |
| `projects/anime-bros/claude-continuation/r15-animations.json` | Validation/state/data record | 822872 | `b9a103ba9d9fd206` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.AirDodge.luau` | Animation data/authoring | 12118 | `7da41926e0cb4c3c` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.AirKick.luau` | Animation data/authoring | 13091 | `7ff228fc03359386` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.AirSpin.luau` | Animation data/authoring | 14886 | `a6958e21277d43ba` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.AirStomp.luau` | Animation data/authoring | 13941 | `bdb51dbf3c27f027` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.AirUp.luau` | Animation data/authoring | 13028 | `042a04c652f85be3` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.CastCharge.luau` | Animation data/authoring | 7671 | `b2750afa1719870f` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.CastForward.luau` | Animation data/authoring | 34813 | `bacda4f260b05adf` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.CastUp.luau` | Animation data/authoring | 17569 | `489baa56da6f9e61` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Crouch.luau` | Animation data/authoring | 4065 | `2f02f8d353c1315a` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.DashStrike.luau` | Animation data/authoring | 33181 | `57dc5b71dd97d1b8` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Defeat.luau` | Animation data/authoring | 28283 | `e241e52d851bd18e` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.DoubleJump.luau` | Animation data/authoring | 12980 | `085d58a855cc031a` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Fall.luau` | Animation data/authoring | 12079 | `70c54425dd0bbd4a` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.GroundSlam.luau` | Animation data/authoring | 19415 | `047b504e86ccfd85` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.HandSign.luau` | Animation data/authoring | 29241 | `a4eef92b69ded6fc` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.HeavyDown.luau` | Animation data/authoring | 19400 | `bbd9e6ca797a09e9` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.HeavyPunch.luau` | Animation data/authoring | 53966 | `06a381a6deeaa423` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.HeavyUp.luau` | Animation data/authoring | 20270 | `867944f0e0d0a266` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Hitstun.luau` | Animation data/authoring | 10330 | `f7fe24068906ee53` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Idle.luau` | Animation data/authoring | 22022 | `dec74d56d5771dee` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Jump.luau` | Animation data/authoring | 9393 | `4bfdb9ad27e57aa1` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Kick.luau` | Animation data/authoring | 17658 | `fe6fc1a8a0d62de7` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.KO.luau` | Animation data/authoring | 15661 | `040b27a0b6c51553` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Land.luau` | Animation data/authoring | 6781 | `f8ea7b68fffff3b0` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Punch1.luau` | Animation data/authoring | 9483 | `41c5d79614276469` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Punch2.luau` | Animation data/authoring | 9487 | `d4ec80a81dfefac1` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Punch3.luau` | Animation data/authoring | 11298 | `ffaff1d02ffe6389` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.RisingStrike.luau` | Animation data/authoring | 18463 | `deb76d59ee57af5c` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Roll.luau` | Animation data/authoring | 13002 | `de5a84fbfa7623fe` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Run.luau` | Animation data/authoring | 14889 | `367102540d38e6a6` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Shield.luau` | Animation data/authoring | 4067 | `5b32e12cbadc1d26` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Slash1.luau` | Animation data/authoring | 9543 | `5400e20503b353f1` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Slash2.luau` | Animation data/authoring | 9513 | `c67553a4015790b1` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Slash3.luau` | Animation data/authoring | 12238 | `6ac2cadbf9d1568b` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.SlashAirDown.luau` | Animation data/authoring | 14052 | `c1265c8bc28afd3a` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.SlashHeavy.luau` | Animation data/authoring | 20411 | `352bdea676a3faf2` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.SlashHeavyUp.luau` | Animation data/authoring | 20365 | `3241627ceaac5cef` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.SlashLow.luau` | Animation data/authoring | 13171 | `0e581959ed09dc6c` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.SlashSpin.luau` | Animation data/authoring | 14905 | `5dda212831ad1a6c` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.SlashUp.luau` | Animation data/authoring | 13130 | `883e92b44902b039` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.SweepKick.luau` | Animation data/authoring | 20445 | `404822176d141c31` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Taunt.luau` | Animation data/authoring | 31881 | `b7201bcc0a1ec473` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Thrust.luau` | Animation data/authoring | 13157 | `f66a28a9f49cc39f` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Tumble.luau` | Animation data/authoring | 12126 | `1d7d7049149ea265` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Ultimate.luau` | Animation data/authoring | 38132 | `ea14a0615462cf05` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Uppercut.luau` | Animation data/authoring | 13082 | `744db211fbaa4b9a` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Assets.Animations.Victory.luau` | Animation data/authoring | 39091 | `c7c0459d66ec0cea` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.AnimPlayer.luau` | Runtime/source mirror | 28521 | `62c44eb4375eb936` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.ArenaAmbience.luau` | Runtime/source mirror | 7652 | `ffe1c1564261d0af` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.CoreCamera.luau` | Runtime/source mirror | 2555 | `ef9f6a3405c372c0` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.CoreInput.luau` | Runtime/source mirror | 8336 | `9fa9bbe3d6001348` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.SFX.luau` | Runtime/source mirror | 6929 | `b91e98a4516c660d` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.Background.luau` | Runtime/source mirror | 5594 | `184c12b6bfa7d45f` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.CharSelect.luau` | Runtime/source mirror | 26117 | `260a03de68390e65` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.Controls.luau` | Runtime/source mirror | 2552 | `d27b2a3f7bc6bdd0` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.Data.luau` | Runtime/source mirror | 6701 | `c4d93d4adfd36280` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.HUD.luau` | Runtime/source mirror | 25944 | `3245bccd363202db` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.Kit.luau` | Runtime/source mirror | 25161 | `10ff239189adb08d` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.luau` | Runtime/source mirror | 6185 | `c0e6a0574d03c9e8` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.MainMenu.luau` | Runtime/source mirror | 19909 | `2483992d99aea675` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.Preview.luau` | Runtime/source mirror | 4132 | `aaea6511cd5c723e` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.Results.luau` | Runtime/source mirror | 9893 | `acbf8629b3fb9505` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.Roster.luau` | Runtime/source mirror | 6101 | `8ae8a3a6d5ec201b` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.Theme.luau` | Runtime/source mirror | 4091 | `289361685a27bd1c` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.UI.Transition.luau` | Runtime/source mirror | 2746 | `c0c94060b7c19956` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Client.VFX.luau` | Runtime/source mirror | 20709 | `f678e6e52eef7b32` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Data.Config.luau` | Runtime/source mirror | 2381 | `b5c527793fc80cab` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Shared.Motor.luau` | Runtime/source mirror | 11444 | `2bcb3588391e9fce` |
| `projects/anime-bros/claude-continuation/src/ReplicatedStorage.Smash.Shared.Roster.luau` | Runtime/source mirror | 8650 | `7c26c5824426300a` |
| `projects/anime-bros/claude-continuation/src/ServerScriptService.SmashServer.Bots.luau` | Runtime/source mirror | 6918 | `15557eb0a3b2ac52` |
| `projects/anime-bros/claude-continuation/src/ServerScriptService.SmashServer.Combat.luau` | Runtime/source mirror | 15555 | `d191a2e0815a39bb` |
| `projects/anime-bros/claude-continuation/src/ServerScriptService.SmashServer.Fighters.luau` | Runtime/source mirror | 9565 | `a22ad11979435202` |
| `projects/anime-bros/claude-continuation/src/ServerScriptService.SmashServer.Main.luau` | Runtime/source mirror | 3403 | `c99f518a0d742dba` |
| `projects/anime-bros/claude-continuation/src/ServerScriptService.SmashServer.Match.luau` | Runtime/source mirror | 10333 | `fddc58ae78a448f5` |
| `projects/anime-bros/claude-continuation/src/ServerScriptService.SmashServer.MovementGuard.luau` | Runtime/source mirror | 1765 | `c72e4d8f3c12c8f4` |
| `projects/anime-bros/claude-continuation/src/StarterPlayer.StarterPlayerScripts.SmashClient.luau` | Runtime/source mirror | 28360 | `48779a73689d2058` |
| `projects/anime-bros/claude-continuation/updated-scripts.json` | Embedded source snapshot | 183217 | `e489b49f30e98bda` |
| `projects/anime-bros/claude-continuation/validation.json` | Validation/state/data record | 2557 | `96a4708c6b52e02e` |

## ultimate-push

Detailed review: [group review](REVIVAL_AND_ULTIMATES_REVIEW.md).

| Original file | Classification | Bytes | SHA-256 prefix |
| --- | --- | ---: | --- |
| `projects/anime-bros/ultimate-push/effects/ARENA_ADOPTION.json` | Asset/provenance data | 3352 | `0d33255e0238c7ed` |
| `projects/anime-bros/ultimate-push/effects/install-assets.luau` | Build/import/adaptation recipe | 2336 | `55a23aea1a4e506c` |
| `projects/anime-bros/ultimate-push/effects/install-toolbox-layers.luau` | Build/import/adaptation recipe | 2618 | `d7930e97e1077bf8` |
| `projects/anime-bros/ultimate-push/effects/PROVENANCE.md` | Plan, report or provenance | 5165 | `726f9630f07f554e` |
| `projects/anime-bros/ultimate-push/effects/UltimateEffects.luau` | Runtime/source mirror | 35315 | `d8d378df06f7cc3e` |
| `projects/anime-bros/ultimate-push/integration-scripts.json` | Embedded source snapshot | 182955 | `9a2a4a7765936efd` |
| `projects/anime-bros/ultimate-push/live-core.json` | Embedded source snapshot | 85102 | `efeb2d4e32fc3695` |
| `projects/anime-bros/ultimate-push/multiplayer-validation.json` | Validation/state/data record | 4999 | `94ac56f9f75fd6f4` |
| `projects/anime-bros/ultimate-push/qa-live-arena.luau` | Test/inspection helper | 1748 | `08c041aa1fe622dd` |
| `projects/anime-bros/ultimate-push/qa-multiplayer-client.luau` | Test/inspection helper | 4767 | `1c52eae8c317c00f` |
| `projects/anime-bros/ultimate-push/qa-multiplayer-server.luau` | Test/inspection helper | 3725 | `81a14184b779ac51` |
| `projects/anime-bros/ultimate-push/README.md` | Plan, report or provenance | 2621 | `24adb7a69c03ac71` |
| `projects/anime-bros/ultimate-push/source-validation.json` | Validation/state/data record | 1125 | `714158a16aa41fa1` |
| `projects/anime-bros/ultimate-push/src/ReplicatedStorage.Smash.Client.CoreCamera.luau` | Runtime/source mirror | 2555 | `ef9f6a3405c372c0` |
| `projects/anime-bros/ultimate-push/src/ReplicatedStorage.Smash.Client.SFX.luau` | Runtime/source mirror | 7033 | `d3e5dfa7bcea58e1` |
| `projects/anime-bros/ultimate-push/src/ReplicatedStorage.Smash.Client.UI.HUD.luau` | Runtime/source mirror | 20267 | `7d1dac06b4c0e705` |
| `projects/anime-bros/ultimate-push/src/ReplicatedStorage.Smash.Client.UI.luau` | Runtime/source mirror | 6185 | `c0e6a0574d03c9e8` |
| `projects/anime-bros/ultimate-push/src/ReplicatedStorage.Smash.Client.UI.UltimateTitles.luau` | Runtime/source mirror | 15046 | `d68ed89bdc3c1141` |
| `projects/anime-bros/ultimate-push/src/ReplicatedStorage.Smash.Client.UltimateDirector.luau` | Runtime/source mirror | 26503 | `5d9950d5bf665687` |
| `projects/anime-bros/ultimate-push/src/ReplicatedStorage.Smash.Client.UltimateEffects.luau` | Runtime/source mirror | 35315 | `d8d378df06f7cc3e` |
| `projects/anime-bros/ultimate-push/src/ReplicatedStorage.Smash.Data.UltimateProfiles.luau` | Runtime/source mirror | 1634 | `6f47f770e61c4085` |
| `projects/anime-bros/ultimate-push/src/ServerScriptService.SmashServer.Combat.luau` | Runtime/source mirror | 16530 | `12aefb95119dbede` |
| `projects/anime-bros/ultimate-push/src/ServerScriptService.SmashServer.Match.luau` | Runtime/source mirror | 10368 | `62a00dd8b2e6fc83` |
| `projects/anime-bros/ultimate-push/src/StarterPlayer.StarterPlayerScripts.SmashClient.luau` | Runtime/source mirror | 29737 | `5a152b0e51f4c6b7` |
| `projects/anime-bros/ultimate-push/VALIDATION.md` | Plan, report or provenance | 4552 | `cb93098f1309b612` |

## fluid-push

Detailed review: [group review](FLUID_PUSH_REVIEW.md).

| Original file | Classification | Bytes | SHA-256 prefix |
| --- | --- | ---: | --- |
| `projects/anime-bros/fluid-push/anim/AdoptToolbox.luau` | Runtime/source mirror | 2712 | `718489a2f06a2b73` |
| `projects/anime-bros/fluid-push/anim/AnimPlayer.luau` | Runtime/source mirror | 34782 | `ab12750554c14fe7` |
| `projects/anime-bros/fluid-push/anim/Build.luau` | Build/import/adaptation recipe | 1916 | `b3bdcba347a1250d` |
| `projects/anime-bros/fluid-push/anim/Forge.luau` | Build/import/adaptation recipe | 16191 | `1514ec3c425e63b2` |
| `projects/anime-bros/fluid-push/anim/Lib.luau` | Animation data/authoring | 12338 | `6ff106c05a0142e5` |
| `projects/anime-bros/fluid-push/anim/manifest.json` | Asset/provenance data | 62228 | `bca18dad54dd40fb` |
| `projects/anime-bros/fluid-push/anim/Manifest.luau` | Animation data/authoring | 491 | `6bcbcdbd64393e81` |
| `projects/anime-bros/fluid-push/anim/MoveAnims.luau` | Animation data/authoring | 7502 | `4a58beeb17c98a12` |
| `projects/anime-bros/fluid-push/anim/Set_combat.luau` | Animation data/authoring | 17750 | `896a875ca1352c24` |
| `projects/anime-bros/fluid-push/anim/Set_loco.luau` | Animation data/authoring | 4991 | `a74fe34ac6839e55` |
| `projects/anime-bros/fluid-push/anim/Set_shared.luau` | Animation data/authoring | 7883 | `1b868e57da3400bc` |
| `projects/anime-bros/fluid-push/anim/verify.json` | Validation/state/data record | 123 | `92c1ac7104112f33` |
| `projects/anime-bros/fluid-push/anim/Verify.luau` | Test/inspection helper | 5623 | `8fc8746ee29f8518` |
| `projects/anime-bros/fluid-push/cine/asset-manifest.json` | Asset/provenance data | 14548 | `106c5a939af45787` |
| `projects/anime-bros/fluid-push/cine/before/ReplicatedStorage.Smash.Client.UI.UltimateTitles.luau` | Baseline/backup source | 15046 | `d68ed89bdc3c1141` |
| `projects/anime-bros/fluid-push/cine/before/ReplicatedStorage.Smash.Client.UltimateDirector.luau` | Baseline/backup source | 26081 | `164cfe9608153707` |
| `projects/anime-bros/fluid-push/cine/before/ReplicatedStorage.Smash.Client.UltimateEffects.luau` | Baseline/backup source | 35315 | `d8d378df06f7cc3e` |
| `projects/anime-bros/fluid-push/cine/before/ReplicatedStorage.Smash.Data.UltimateProfiles.luau` | Baseline/backup source | 1633 | `a3bdbe56955a7f52` |
| `projects/anime-bros/fluid-push/cine/captures/gojo-final.png` | Rendered capture | 331355 | `ef9bda9378ae76d1` |
| `projects/anime-bros/fluid-push/cine/captures/gojo.png` | Rendered capture | 296589 | `1c3e59d72bd2d8c9` |
| `projects/anime-bros/fluid-push/cine/captures/megumi.png` | Rendered capture | 327062 | `f43e13de76d8eec0` |
| `projects/anime-bros/fluid-push/cine/captures/tanjiro.png` | Rendered capture | 324564 | `717cd0e64e7e2ec3` |
| `projects/anime-bros/fluid-push/cine/captures/zoro.png` | Rendered capture | 333907 | `0da0512a3944b827` |
| `projects/anime-bros/fluid-push/cine/multiplayer-first-pass.json` | Validation/state/data record | 5878 | `41c8556314075b37` |
| `projects/anime-bros/fluid-push/cine/multiplayer-validation.json` | Validation/state/data record | 5710 | `adbc3dfbeed9380b` |
| `projects/anime-bros/fluid-push/cine/qa-edit-preview.luau` | Test/inspection helper | 2623 | `acfd366ce991d9b0` |
| `projects/anime-bros/fluid-push/cine/qa-multiplayer-client.luau` | Test/inspection helper | 8371 | `e171738bab70fbd2` |
| `projects/anime-bros/fluid-push/cine/qa-multiplayer-server.luau` | Test/inspection helper | 3729 | `a7441521f1d407a4` |
| `projects/anime-bros/fluid-push/cine/sculpt-layers.luau` | Build/import/adaptation recipe | 10669 | `d578e9c1c4743696` |
| `projects/anime-bros/fluid-push/cine/UltimateDirector.luau` | Runtime/source mirror | 28091 | `dd643228eac6c3d9` |
| `projects/anime-bros/fluid-push/cine/UltimateEffects.luau` | Runtime/source mirror | 46978 | `8927fedc9a0066d3` |
| `projects/anime-bros/fluid-push/final-state.json` | Validation/state/data record | 486 | `37cdb7c7606bfd7c` |
| `projects/anime-bros/fluid-push/gameplay/Bots.luau` | Runtime/source mirror | 11870 | `44dfe812327e9aa3` |
| `projects/anime-bros/fluid-push/gameplay/Combat.luau` | Runtime/source mirror | 30858 | `12ca3e13fe40e146` |
| `projects/anime-bros/fluid-push/gameplay/complete_client.py` | Source generation/patch recipe | 6826 | `938034233aadf68c` |
| `projects/anime-bros/fluid-push/gameplay/complete_server.py` | Source generation/patch recipe | 6773 | `2abaa06e7ab43ac3` |
| `projects/anime-bros/fluid-push/gameplay/Config.luau` | Runtime/source mirror | 6187 | `f2fb455262860ed5` |
| `projects/anime-bros/fluid-push/gameplay/Controls.luau` | Runtime/source mirror | 3361 | `052d2ec9b2f7e642` |
| `projects/anime-bros/fluid-push/gameplay/cooldown-changes.json` | Validation/state/data record | 1274 | `68f606ae26cf975c` |
| `projects/anime-bros/fluid-push/gameplay/CoreCamera.luau` | Runtime/source mirror | 2556 | `8141f44831719364` |
| `projects/anime-bros/fluid-push/gameplay/CoreInput.luau` | Runtime/source mirror | 9182 | `9d074692e0d99f4e` |
| `projects/anime-bros/fluid-push/gameplay/Fighters.luau` | Runtime/source mirror | 11677 | `36aa59d74c701429` |
| `projects/anime-bros/fluid-push/gameplay/gojo.luau` | Runtime/source mirror | 11920 | `6b923fd3c5caf59f` |
| `projects/anime-bros/fluid-push/gameplay/Hotbar.luau` | Runtime/source mirror | 6573 | `b773269121cc11da` |
| `projects/anime-bros/fluid-push/gameplay/HUD.luau` | Runtime/source mirror | 20268 | `c6dfcd978475a7d2` |
| `projects/anime-bros/fluid-push/gameplay/Kit.luau` | Runtime/source mirror | 25162 | `ad8578d436732a8d` |
| `projects/anime-bros/fluid-push/gameplay/live-validation.json` | Validation/state/data record | 2349 | `4aba8fba7ec00e6b` |
| `projects/anime-bros/fluid-push/gameplay/luffy.luau` | Runtime/source mirror | 11738 | `d4b3230aaeda9d37` |
| `projects/anime-bros/fluid-push/gameplay/Main.luau` | Runtime/source mirror | 6538 | `9261e1219f152714` |
| `projects/anime-bros/fluid-push/gameplay/Match.luau` | Runtime/source mirror | 10369 | `96301ad6b40650ac` |
| `projects/anime-bros/fluid-push/gameplay/megumi.luau` | Runtime/source mirror | 12625 | `304632c3735eb7fc` |
| `projects/anime-bros/fluid-push/gameplay/Motor.luau` | Runtime/source mirror | 23654 | `103c813fa5605713` |
| `projects/anime-bros/fluid-push/gameplay/MovementGuard.luau` | Runtime/source mirror | 2131 | `6d703ee3f4042184` |
| `projects/anime-bros/fluid-push/gameplay/qa-late-move.luau` | Test/inspection helper | 2731 | `2d6bd4b4c389795d` |
| `projects/anime-bros/fluid-push/gameplay/qa-pure.luau` | Test/inspection helper | 8076 | `ecc629c8aa901962` |
| `projects/anime-bros/fluid-push/gameplay/Roster.luau` | Runtime/source mirror | 14024 | `e212bb079db7be60` |
| `projects/anime-bros/fluid-push/gameplay/Rules.luau` | Runtime/source mirror | 3567 | `39175635160671aa` |
| `projects/anime-bros/fluid-push/gameplay/SmashClient.luau` | Runtime/source mirror | 42409 | `82d3c1d8906381c7` |
| `projects/anime-bros/fluid-push/gameplay/sukuna.luau` | Runtime/source mirror | 12469 | `d98bc47ab8fb8f49` |
| `projects/anime-bros/fluid-push/gameplay/tanjiro.luau` | Runtime/source mirror | 13519 | `191e9ddae66a4773` |
| `projects/anime-bros/fluid-push/gameplay/Theme.luau` | Runtime/source mirror | 4092 | `dddc09236aef7c7d` |
| `projects/anime-bros/fluid-push/gameplay/tune_fighters.py` | Source generation/patch recipe | 2667 | `02060fc54475ca7f` |
| `projects/anime-bros/fluid-push/gameplay/yuji.luau` | Runtime/source mirror | 11272 | `72fec0fd6c2bd9ee` |
| `projects/anime-bros/fluid-push/gameplay/zenitsu.luau` | Runtime/source mirror | 13696 | `7a85997de25a1d10` |
| `projects/anime-bros/fluid-push/gameplay/zoro.luau` | Runtime/source mirror | 12619 | `9a7edaedd2a22973` |
| `projects/anime-bros/fluid-push/HANDOFF.md` | Plan, report or provenance | 11199 | `0639d4e938186b6f` |
| `projects/anime-bros/fluid-push/titles-alt/UltimateTitles.cutscene-alt.luau` | Runtime/source mirror | 81950 | `5b14fa8300a4158e` |
| `projects/anime-bros/fluid-push/titles/PreviewQA.luau` | Test/inspection helper | 4681 | `0ed78c7fa5e8c154` |
| `projects/anime-bros/fluid-push/titles/REPORT.md` | Plan, report or provenance | 7050 | `6b376a2e10f0b38d` |
| `projects/anime-bros/fluid-push/titles/sukuna-hidden-fit-probe.json` | Validation/state/data record | 5354 | `13b83da7166b0f18` |
| `projects/anime-bros/fluid-push/titles/UltimateTitles.luau` | Runtime/source mirror | 14538 | `362fa7acfeb47c87` |
| `projects/anime-bros/fluid-push/titles/verification.json` | Validation/state/data record | 620 | `20c30f512079a75c` |
| `projects/anime-bros/fluid-push/vfx/Build_gojo.luau` | Build/import/adaptation recipe | 12823 | `d6b326f7e5d82bed` |
| `projects/anime-bros/fluid-push/vfx/Build_sukuna.luau` | Build/import/adaptation recipe | 13992 | `a1dcdb751aa4cfc5` |
| `projects/anime-bros/fluid-push/vfx/Builder.luau` | Build/import/adaptation recipe | 16813 | `9bf812d6d0d8286a` |
| `projects/anime-bros/fluid-push/vfx/BuildOverlay.luau` | Build/import/adaptation recipe | 9018 | `a6c9d1f5440b40cc` |
| `projects/anime-bros/fluid-push/vfx/BuildRoster.luau` | Build/import/adaptation recipe | 13094 | `e44e5bb30b8fc2e8` |
| `projects/anime-bros/fluid-push/vfx/MoveVfx.luau` | Runtime/source mirror | 54835 | `6a85557bdb349a42` |
| `projects/anime-bros/fluid-push/vfx/REPORT.md` | Plan, report or provenance | 11778 | `d59ae3fdc8a4eee4` |
| `projects/anime-bros/fluid-push/vfx/SFX.luau` | Runtime/source mirror | 7884 | `eb642e0048910870` |
| `projects/anime-bros/fluid-push/vfx/verification.json` | Validation/state/data record | 69988 | `d952aa212f99c182` |
| `projects/anime-bros/fluid-push/vfx/VFX.luau` | Runtime/source mirror | 27029 | `13035c1a23fff793` |

## v4-adaptation

Detailed review: [group review](V4_AND_BINARY_REVIEW.md).

| Original file | Classification | Bytes | SHA-256 prefix |
| --- | --- | ---: | --- |
| `projects/anime-bros/v4-adaptation/assets/COMPARISON.txt` | Plan, report or provenance | 5148 | `7386302199920e12` |
| `projects/anime-bros/v4-adaptation/assets/differences.json` | Asset/provenance data | 26862 | `df7977515ea05973` |
| `projects/anime-bros/v4-adaptation/assets/donor-manifest.json` | Asset/provenance data | 950292 | `da40ef4cbb0b0d98` |
| `projects/anime-bros/v4-adaptation/assets/inspect-template.luau` | Build/import/adaptation recipe | 4547 | `b3bd49072c4d4eb9` |
| `projects/anime-bros/v4-adaptation/assets/restore-variants.luau` | Build/import/adaptation recipe | 9264 | `1370f751a7641523` |
| `projects/anime-bros/v4-adaptation/assets/target-before-manifest.json` | Asset/provenance data | 960993 | `8bc51ba7e7ef942a` |
| `projects/anime-bros/v4-adaptation/assets/template-mapping.json` | Asset/provenance data | 1760 | `abccdf247be242b5` |
| `projects/anime-bros/v4-adaptation/assets/template-summary.json` | Asset/provenance data | 49828 | `b97a75b0f7ff2f6b` |
| `projects/anime-bros/v4-adaptation/assets/variants-verified.json` | Validation/state/data record | 146280 | `77d98104d5b9a6f4` |
| `projects/anime-bros/v4-adaptation/donor/VFX.luau` | Baseline/backup source | 20705 | `e6dc04be43084725` |
| `projects/anime-bros/v4-adaptation/final-state.json` | Validation/state/data record | 311 | `20aefd674a042959` |
| `projects/anime-bros/v4-adaptation/luffy-final.png` | Rendered capture | 337082 | `ae22c609eac120a5` |
| `projects/anime-bros/v4-adaptation/qa-client.luau` | Test/inspection helper | 10346 | `50659580ad3083d4` |
| `projects/anime-bros/v4-adaptation/qa-final-after-light-pass.json` | Validation/state/data record | 8204 | `7209af13da0944d6` |
| `projects/anime-bros/v4-adaptation/qa-final-run.json` | Validation/state/data record | 8201 | `5a39c3fa21180c43` |
| `projects/anime-bros/v4-adaptation/qa-first-run.json` | Validation/state/data record | 19280 | `7b74d26636646418` |
| `projects/anime-bros/v4-adaptation/qa-preview.luau` | Test/inspection helper | 3409 | `1cfba6078b41f583` |
| `projects/anime-bros/v4-adaptation/qa-server.luau` | Test/inspection helper | 4207 | `e40de91dfc76ce3d` |
| `projects/anime-bros/v4-adaptation/REPORT.txt` | Plan, report or provenance | 4502 | `3cc64ed7f9789d38` |
| `projects/anime-bros/v4-adaptation/runtime/MoveVfx.luau` | Runtime/source mirror | 79561 | `3f32538dca5fe984` |
| `projects/anime-bros/v4-adaptation/runtime/RestoreNormalVfx.luau` | Build/import/adaptation recipe | 5894 | `d4054cf4dc7ba38f` |
| `projects/anime-bros/v4-adaptation/runtime/SmashClient.luau` | Runtime/source mirror | 43431 | `7d80635de146facb` |
| `projects/anime-bros/v4-adaptation/runtime/UltimateDirector.luau` | Runtime/source mirror | 28092 | `39b19c866ab43b21` |
| `projects/anime-bros/v4-adaptation/runtime/UltimateEffects.luau` | Runtime/source mirror | 50430 | `37bcdf29a5700ae7` |
| `projects/anime-bros/v4-adaptation/runtime/UltimateSequence.luau` | Runtime/source mirror | 23511 | `694f70c041b9869f` |
| `projects/anime-bros/v4-adaptation/runtime/VerifyVfxHandles.luau` | Test/inspection helper | 4336 | `ae93d7df590fdad4` |
| `projects/anime-bros/v4-adaptation/runtime/VFX.luau` | Runtime/source mirror | 31092 | `41eff6e285b5706c` |
| `projects/anime-bros/v4-adaptation/target/SmashClient.luau` | Baseline/backup source | 41295 | `b1da43df4eec408a` |
| `projects/anime-bros/v4-adaptation/target/UltimateDirector.luau` | Baseline/backup source | 28091 | `dd643228eac6c3d9` |
| `projects/anime-bros/v4-adaptation/target/UltimateEffects.luau` | Baseline/backup source | 46978 | `8927fedc9a0066d3` |
| `projects/anime-bros/v4-adaptation/target/UltimateProfiles.luau` | Baseline/backup source | 1633 | `a3bdbe56955a7f52` |
| `projects/anime-bros/v4-adaptation/target/VFX.luau` | Baseline/backup source | 27030 | `ddf14b77d1455a7c` |

## Plugin edition

This report preserves the dated workspace review. Original project paths identify source artifacts in the author's workspace; those game files and assets are not bundled in Rodexbot. See [the production guide index](../../production-guide.md) for the portable instructions. Historical tests are evidence from the archive, not tests rerun by installing this plugin.
