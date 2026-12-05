# Combat audio

Use this guide to design, route and test sound for melee and ability combat: a cue sheet, outcome-driven triggers, the Roblox audio graph and its pitfalls, client scheduling, and a layering recipe for punches. Gameplay authority stays on the server; sound reports outcomes and never decides them. See [Animation, VFX and cinematics](animation-vfx-and-cinematics.md) for the action contract and [Polish](../polish/guide.md) for general feedback rules.

Evidence labels: `(Measured)` measured in Roblox Studio; `(Docs)` stated by Creator Docs; `(Field note)` observed in a real project, not reproduced; `(Unverified)` research or a proposed starting value, tune it in Studio before relying on it.

## Cue sheet

Write one row per cue before choosing assets. Columns:

| Column | What to record |
| --- | --- |
| Action ID and variant | Stable move name; ground, air, charged or branch variant |
| Phase | One of the six phases below |
| Expected outcome | Attempt, hit, block, counter, miss, armor, interrupted |
| Source position | Attacker limb, target, contact point, world point, or non-positional |
| Listener scope | Attacker only, participants, nearby players, everyone |
| Start and stop rules | Trigger event, stop or fade condition, loop end |
| Asset and permission | Owner, license, upload status, permitted experience |
| Mixer route | Effects, voice, music, UI bus or `SoundGroup` |
| Importance | Gameplay-critical warning versus optional spectacle |
| Max concurrency | Per actor and per scene; what gets dropped first |
| Fallback | Behavior when the asset is missing, slow, private or muted |

Name the owner that releases loops and temporary mix changes on hit, miss, interruption, character reset, player removal and round end. Mark every time as proposed until measured in the target game.

## Six phases

| Phase | Cue | Trigger and prediction rule |
| --- | --- | --- |
| Input and anticipation | Cloth, body shift, short tension | May be predicted locally on an accepted-looking attempt. Cancel or fade on server rejection. Opponents need a readable tell when the design gives them counterplay. |
| Travel or swing | Directional whoosh, slash, energy travel, motor loop | Starts from the action timeline, never from a confirmed hit. A loop needs a start, an end condition and a cancel path. |
| Confirmed contact | Short transient plus body or material accent | Only from the server outcome. A whiff never plays a contact sound. Block, armor and counter each get a deliberately different cue. |
| Environment | Surface break, rubble, dust, prop resonance | From the validated prop or surface outcome. Treat physical prop collision and decorative fragments as separate cues. |
| Tail and recovery | Decay, debris, room response, character reset | Short enough that the next decision is audible. Fade owned tails on cancel. |
| Ultimate or cinematic | Participant stinger, altered mix | State who hears it, whether world sounds stay spatial, how it ends and what late or absent players get. Keep useful bystander cues. |

(Unverified) for every row: proposed production rules from the battlegrounds research, not measurements of any game.

Build and test one ordinary move with a plain swing and contact pass before scoring a cinematic ultimate.

## Route through the audio graph

Roblox now discourages `Sound`, `SoundGroup` and `SoundEffect` for new work in favor of audio objects (Docs). Use the project's existing architecture first: an established legacy mix may be the right integration point. Do not mix the two systems as if their routing and replication behaved the same.

Positional graph: `AudioPlayer` → `Wire` → `AudioEmitter` in the world; `AudioListener` → `Wire` → `AudioDeviceOutput`. The emitter's parent sets its position and its distance-attenuation curve shapes falloff. The listener sits on the camera or the character root depending on `SoundService.DefaultListenerLocation`; set it in Studio rather than from scripts.

Pitfalls:

- A `Wire` reports `Connected` only when source, target and both pin names are valid and the graph has no cycle (Docs). Check `Connected` after building a graph and log a fallback if it stays false.
- `AudioPlayer.IsReady` is local and can turn false again if the asset is unloaded under extreme memory pressure (Docs). Check it before a time-critical play; do not cache "loaded" forever.
- `AudioPlayer.Ended` does not fire for a looping player or when playback is stopped early (Docs). Never make `Ended` the only cleanup path; stop and destroy from the action owner.
- `AudioPlayer:Play()` and `Stop()` replicate from server to client (Docs). That does not mean a client-started player reaches anyone else.
- `AudioPlayer.AssetId` is deprecated; set `Asset` (Docs).
- Changing playback speed changes pitch as well as duration, on both `AudioPlayer` and `Sound`.

## Legacy Sound pitfalls

- A `Sound` under a part or attachment is positional; under `Workspace` or `SoundService` it is background audio. A part and an attachment roll off differently; audition rolloff from the real listener.
- Check `Sound.IsLoaded` before connecting to `Loaded`: the event fires only at load time, so waiting on it for an already-loaded sound yields forever (Docs). Add a timeout so a missing asset never stalls combat.
- `TimeLength` is 0 until the sound loads, and `TimePosition` does not replicate (Docs).
- Check the experience's `SoundService.RespectFilteringEnabled` before assuming how a locally played legacy sound reaches other players; confirm with two real clients.
- Nested `SoundGroup`s multiply volume. Groups are not a substitute for wiring an `AudioPlayer` graph.

## Synchronize to the action clock

The server broadcasts small validated **cue IDs**, never asset IDs or instance paths: action ID, outcome, participants, position, action generation and an authoritative start time. Each client resolves the cue ID against its own trusted asset table. A client must never be able to ask the server to play an arbitrary asset for others.

On receipt:

1. Compute elapsed time from the shared server-time start (see [server-time presentation clock](animation-vfx-and-cinematics.md#server-time-presentation-clock)).
2. If a short one-shot has already finished, skip it. Seek a longer sound only when it is ready, seeking is supported and the result still sounds coherent.
3. Tie every start, stop and fade to the action generation so a stale stop cannot cut a newer move. Track a long charge or pull loop's start and stop separately and make the stop idempotent.
4. Gameplay works with audio muted, failed or late.

`SoundService:GetMixerTime()` is a sample-accurate local mixer clock that starts at an arbitrary value and differs between machines (Docs). `AudioPlayer:Play(atTime)` and `Stop(atTime)` schedule against it and return an action ID that `Cancel()` can revoke (Docs). Never send one client's mixer time to another. To schedule an authoritative start, map it locally:

```luau
--!strict
local SoundService = game:GetService("SoundService")

local function mixerTimeFor(serverStart: number): number
	local lead = serverStart - workspace:GetServerTimeNow()
	return SoundService:GetMixerTime() + math.max(lead, 0)
end
```

Pass the result to `Play(atTime)` for cues that start in the future; play or skip late cues immediately by the rule above. Measure drift and late-arrival behavior under the Network Simulator (Unverified).

## Layer a punch

A heavy hit splits into frequency jobs, from a sound designer's from-scratch foley demonstration:

| Band | Job | Starting sources and processing |
| --- | --- | --- |
| Weight (low) | Mass and power | A thudding material impact pitched down one octave; a resonant low boost near 80 Hz |
| Body (mid) | Material identity | A wet or meaty impact trimmed to its first transient, low end lifted |
| Attack (high) | Sharp onset that reads on small speakers | Crisp cracks or a distorted open-hand slap; parallel high-frequency distortion automated around the transient |

Add a separate swing layer (cloth and a light metal swish) before contact and, if wanted, a short outdoor-impulse reverb tail around 2.5 s of decay. (Unverified) for the table and tail: one creator's example settings from captions, not tested in Roblox.

Process:

1. Spot the action: swing, confirmed contact, aftermath as separate events.
2. Record or license sources; keep owner, license and an editable master for each.
3. Trim leading silence and clicks; place the perceptual onset on the authored contact frame.
4. Solo each layer, then combine at equal perceived loudness. Remove any layer that masks the transient, voices or defense cues. One well-shaped sample that reads is enough; layering is a tool, not a quota.
5. Vary pitch and gain sparingly, only after the base cue is recognizable.

## Anime-style punches

From a film sound designer's anime example (Unverified, caption-based):

- Put the onset on the first visible contact, not the wind-up.
- A stylized hit can trade a realistic punch for an explosive, sustained sound whose tail follows the visible shockwave. Match tail length to the action, not to a house rule.
- Pull layer levels down so they have room together before adding distortion; compare processed and dry.
- Keep the low tail from one candidate and the attack from another when neither does both jobs.
- Crossfade into a separately processed reverb tail and align transients; listen for clicks at the join.

From a fight-scene redesign (Unverified): mark empty placeholder cues on the timeline first so dense moments are not missed; keep a flurry light and fast so the big hit stands out; shorten a blast's tail when it overlaps the next flurry instead of stacking both.

## Mix checks

| Scenario | Pass condition |
| --- | --- |
| Hit, whiff, block, counter | Each outcome has a distinct cue; no false contact on a miss |
| Two fighters, multi-hit, crowded server | No masking or clipping; concurrency limits never drop warning cues |
| Close-up camera, far observer, off-screen attacker | Listener position, emitter position and rolloff sound right; cinematic mix returns to normal |
| Missing, private or slow asset | Combat continues; no indefinite wait; no unapproved fallback asset |
| Denied request, interrupt, death, respawn, disconnect | Predicted cue and loops stop; an old stop cannot affect a newer action; no stuck mix |
| Latency, late join, packet loss | Expired one-shots skip; loops reconcile to the current state |
| Phone speakers, headphones, mono, muted | The attack band still reads on small speakers with little bass; critical information has a visual equivalent |

Leave headroom before any limiter so repeated hits and several fighters do not clip. Waveform size is not loudness; judge by ear on the target devices. Give players separate effects, music, voice and taunt volume controls; a community reference reports that layout for one battlegrounds game (Unverified).

Sources: [AudioPlayer](https://create.roblox.com/docs/reference/engine/classes/AudioPlayer), [SoundService](https://create.roblox.com/docs/reference/engine/classes/SoundService), [Wire](https://create.roblox.com/docs/reference/engine/classes/Wire), [Sound](https://create.roblox.com/docs/reference/engine/classes/Sound), [Audio objects](https://create.roblox.com/docs/audio/objects), [Sound objects](https://create.roblox.com/docs/sound/objects), [Accessibility](https://create.roblox.com/docs/production/publishing/accessibility), [How To Make Combat Sound Effects From Scratch](https://www.youtube.com/watch?v=byZFpzg5LFI&t=115s), [Designing Punches with Matt Yocum](https://www.youtube.com/watch?v=rgnAOVRyebE&t=2780s), [One-Punch Man Sound Re-Design](https://www.youtube.com/watch?v=ffAJycod840&t=1244s), [game-audio workflow tutorial](https://www.youtube.com/watch?v=vsuLEM0I7x0&t=141s); `memory_workspace/wiki/roblox/07-game-design-and-combat/research/2026-10-28-battlegrounds-combat/combat-audio.md`, `combat-foley-from-scratch.md`, `anime-punch-layering.md`, `anime-combat-audio-spotting.md`.
