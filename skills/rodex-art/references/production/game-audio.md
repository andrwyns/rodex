# Game audio

Use this guide for the whole soundscape of a Roblox game: which audio system to build on, the mix bus layout, spatial sound, adaptive music, UI and ambience, footsteps, performance, asset permissions, accessibility and acceptance checks. For melee and ability cues (cue sheet, outcome-driven triggers, mixer-clock scheduling, punch layering) use [Combat audio](combat-audio.md); this guide does not repeat it. Gameplay never waits on audio, and sound reports outcomes the server has already decided.

Evidence labels: `(Docs)` stated by Creator Docs; `(Unverified)` a production technique or proposed starting value, not a Roblox measurement. Tune every number by ear in the target game.

## Choose the system

| | Audio API | Legacy sound |
| --- | --- | --- |
| Classes | `AudioPlayer`, `AudioEmitter`, `AudioListener`, `AudioDeviceOutput`, `Wire`, effects such as `AudioFader`, `AudioEqualizer`, `AudioFilter`, `AudioReverb`, `AudioCompressor`, `AudioLimiter`, `AudioAnalyzer` | `Sound`, `SoundGroup`, `SoundEffect` subclasses (`CompressorSoundEffect`, `ReverbSoundEffect`), `SoundService` listener and reverb settings |
| Status | Current. None of these classes is tagged Beta or Deprecated in the API reference (Docs) | Still functional, but Roblox discourages `Sound`, `SoundGroup` and `SoundEffect` for new work (Docs) |
| Routing | Explicit graph: every stream travels over a `Wire` from an output pin to an input pin | Implicit: parent decides position, `Sound.SoundGroup` decides the mix group |
| Use for | New games and new subsystems; voice, text-to-speech and speech-to-text; anything needing sidechain ducking, per-listener mixes or acoustic simulation | An existing game whose mix is built on Sounds; quick Toolbox inserts, which arrive as `Sound` instances (Docs) |

The systems do not share a mix. `Wire` connects only the audio classes it lists, and `Sound` and `SoundGroup` are not among them (Docs). `SoundService.AmbientReverb` only affects `Sound` objects, not the Audio API (Docs), and `SoundService` listener, rolloff, Doppler and volumetric settings likewise apply only to Sounds. A game that runs both needs two volume paths for every player setting, so migrate one category at a time and keep each category in one system. `SoundService.CharacterSoundsUseNewApi` switches the default character sounds between the two (Docs).

## Mix architecture

Build one client-side graph that every category passes through. All Audio API processing is disabled on the server to conserve resources (Docs), so mixing, analysis and player settings belong to the client.

```text
2D sources:     AudioPlayer -> Wire -> category AudioFader
3D sources:     AudioPlayer -> Wire -> AudioEmitter (AudioInteractionGroup = category)
                AudioListener (same group, on the camera) -> Wire -> category AudioFader
Every category: AudioFader -> Wire -> master AudioLimiter -> Wire -> AudioDeviceOutput
```

Categories: Music, Sfx, Ui, Ambience, Voice. A listener only hears emitters that share its interaction group (Docs), so one listener per spatial category keeps 3D sounds under the matching slider. One listener per category at the same position is a design combining documented features (Unverified): measure its client cost. When you own the graph, set `SoundService.DefaultListenerLocation` to `None` in Studio; `Camera` and `Character` create their own listener wired straight to a new `AudioDeviceOutput` (Docs), which would bypass your buses.

An `AudioDeviceOutput` with no `Player` is heard by everyone (Docs). Build the graph in a client script, or set `Player` to the local player when the graph lives in a replicated container.

```luau
--!strict
local SoundService = game:GetService("SoundService")

local function connect(source: Instance, target: Instance, pin: string?): Wire
	local wire = Instance.new("Wire")
	wire.SourceInstance = source
	wire.TargetInstance = target
	wire.TargetName = pin or "Input"
	wire.Parent = target
	return wire
end

local output = Instance.new("AudioDeviceOutput")
output.Parent = SoundService
local limiter = Instance.new("AudioLimiter")
limiter.MaxLevel = -1
limiter.Parent = SoundService
connect(limiter, output)

local buses: { [string]: AudioFader } = {}
for _, name in { "Music", "Sfx", "Ui", "Ambience", "Voice" } do
	local fader = Instance.new("AudioFader")
	fader.Name = name
	fader.Parent = SoundService
	connect(fader, limiter)
	buses[name] = fader
end

local camera = workspace.CurrentCamera
for _, name in { "Sfx", "Ambience" } do
	local listener = Instance.new("AudioListener")
	listener.AudioInteractionGroup = name
	listener.Parent = camera
	connect(listener, buses[name])
end
```

Re-parent the listeners if `workspace.CurrentCamera` is replaced. Check `Wire.Connected` after building (see [Combat audio](combat-audio.md#route-through-the-audio-graph) for wire pitfalls).

### Ducking

`AudioCompressor` has an extra **Sidechain** input pin; when wires feed it, the threshold analyzes those streams instead of the input, which ducks one stream in response to another (Docs). Duck music under dialogue by inserting a compressor between the Music fader and the limiter and wiring the Voice fader's output to its `Sidechain` pin. Starting values (Unverified): `Threshold` −30 dB, `Ratio` 4, `Attack` 0.01, `Release` 0.4; aim for 4 to 8 dB of reduction, not silence. The legacy equivalent is a `CompressorSoundEffect` on the low-priority `SoundGroup` with its `SideChain` set to the priority group (Docs).

For scripted ducks (a cutscene, a pause menu), tween a dedicated duck `AudioFader` placed in series with the category fader (Unverified). Keep the player's slider on one fader and the duck on another so a tween never overwrites a setting.

### Loudness and player settings

- `AudioPlayer.Volume` and `AudioFader.Volume` multiply amplitude and range from 0 to 10 (Docs). `Sound.Volume` also ranges 0 to 10 and defaults to 0.5, and `SoundGroup.Volume` multiplies the volume of its Sounds (Docs). Convert with `AudioMix.decibelsToGain` and `gainToDecibels`: −6 dB is roughly half amplitude.
- Normalize masters before upload so faders start near 1 (Unverified): one integrated-loudness target per category, peaks below −1 dBFS, music beds quieter than gameplay cues. Leave headroom before the master limiter.
- Measure in a client playtest with an `AudioAnalyzer` wired to the master; `PeakLevel` and `RmsLevel` report the last audio buffer and are always 0 on the server (Docs). Disable `SpectrumEnabled` when you only need levels; it greatly reduces the analyzer's CPU cost (Docs).
- Offer separate sliders for music, sound effects and speech; Roblox's accessibility guidance recommends volume controls for different "groups" of audio (Docs). Store values 0 to 1, apply them to the category faders, and save them with player data. Roblox's own master volume (`UserGameSettings.MasterVolume`) is not script-accessible (Docs); do not try to replace it.

## Spatial audio

**Audio API.** An emitter plays from its parent's world position when the parent is an `Attachment`, `Camera` or `PVInstance`; under any other parent it is silent (Docs). Set rolloff with `DistanceAttenuationMode` (`Inverse`, `InverseTapered`, `Linear`, `LinearSquared` or `Custom`) and `DistanceAttenuationBounds`; the mode defaults to `Custom` and the bounds to `[4, 10000]` studs (Docs). The bounds apply only when the mode is a preset other than `Custom` (Docs), so pick a preset before tuning them. `Custom` uses `SetDistanceAttenuation`, a distance-to-volume table of up to 400 points, or an inverse rolloff when no curve is set (Docs). `SetAngleAttenuation` makes a source directional, such as a monster that is loudest when facing the player (Docs). `GetAudibilityFor(listener)` returns 0 to 1 including distance and angle (Docs), useful for captions and indicators.

**Legacy.** A `Sound` under a `BasePart` or `Attachment` is positional; under `Workspace` or `SoundService` it is global (Docs). `RollOffMode` defaults to `Inverse`; with `Inverse` or `Linear`, a low `RollOffMaxDistance` makes sound cut off abruptly at the edge, so raise it for gradual fades (Docs). With `SoundService.VolumetricAudio` enabled, a Sound in a block, sphere or cylinder part emits from the whole part, useful for rain or crowd zones (Docs).

**Listener.** `Character` hears from the character's position with the camera's orientation; `Camera` hears from the camera position and orientation (Docs). Use `Character` for third-person games where the camera orbits far from the avatar, so nearby sounds stay consistent with the body; use `Camera` for first-person, top-down and cinematic views (Unverified).

**Placement and distances (Unverified).** Attach emitters to the moving part that makes the sound (a door hinge, an engine attachment), not to a model root. Give gameplay warnings a long, gentle tail so they read off-screen; keep small props short (with a preset mode, Bounds max around 30 to 60 studs) so a crowded room does not smear. Audition every distance from the real camera, never by reading the curve.

**Occlusion.** `AcousticSimulationEnabled` on `SoundService`, the emitter and the listener adds occlusion through walls, diffraction around corners and reverberation; all three must be true (Docs). Without it, raycast from listener to emitter on a low rate (4 to 10 Hz) and lerp an `AudioFilter` low-pass or `AudioEqualizer` high band per emitter (Unverified); cap how many emitters you trace.

## Music

- **Layers.** Start all stems of a cue together with `AudioPlayer:Play(atTime)` on the same `SoundService:GetMixerTime()` value so they stay sample-aligned (Docs: scheduling is sample-accurate). Drive stem faders from one intensity value with `AudioMix.layerGains`; keep 2 to 4 stems per cue (Unverified).
- **Intensity states.** Map game state to intensity (explore 0, alert 0.4, combat 0.8, boss 1) on the client, with a hold time before dropping so short pauses do not cause pumping (Unverified). Reuse `StateMachine` for the states.
- **Crossfades.** For a new track, schedule the incoming player on a beat with `Play(atTime)`, then fade both over 1 to 4 s with the gains from `AudioMix.equalPower` so loudness holds through the transition (Unverified).
- **Loops.** `Looping` repeats the asset, `LoopRegion` loops a section after an intro, and `Looped` fires each pass (Docs). A loop is seamless only when its end and start match exactly in the edited file (Docs).
- **Loading.** `AudioPlayer.IsReady` turns true when loaded and buffered; with `AutoLoad` false the asset loads on first play (Docs). Preload only what the first minute needs: Roblox lists preloading more assets than required as a common load-time mistake (Docs). `ContentProvider:PreloadAsync` yields until content loads, reports each asset's status to a callback and does not error on failures (Docs).
- Keep one music owner. Stop and destroy finished players; a game with dozens of idle music players wastes memory (Unverified).

```luau
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AudioMix = require(ReplicatedStorage.Shared.AudioMix)

local layers: { AudioMix.Layer } = {
	{ name = "Pad", enter = 0, full = 0 },
	{ name = "Percussion", enter = 0.3, full = 0.6 },
	{ name = "Lead", enter = 0.7, full = 1 },
}

local function applyIntensity(stems: { [string]: AudioFader }, intensity: number)
	for name, gain in AudioMix.layerGains(layers, intensity) do
		stems[name].Volume = gain
	end
end
```

## UI, ambience and footsteps

**UI and microinteractions (Unverified).** Play UI sounds in client scripts on the Ui bus, non-positional. Keep them short (under 150 ms for clicks and hovers), dry and quieter than gameplay cues. Give confirm, cancel, error, purchase and reward distinct pitch contours (up for success, down for failure). Skip hover sounds on touch, throttle repeats to about one per 50 ms, and do not play sounds for scroll or drag frames. Tie the sound to the same state change as the visual feedback so neither can play without the other.

**Ambience.** Layer one quiet 2D bed per zone (wind, room tone), a few positional spot emitters (a waterfall, a generator) and sparse random one-shots (birds, creaks) chosen with a picker (Unverified). Crossfade beds on zone change with `AudioMix.equalPower`; stop spot emitters that stream out. For room character, retune one `AudioReverb` on the Ambience and Sfx paths per zone (Unverified); `SoundService.AmbientReverb` reverbs legacy Sounds only (Docs).

**Footsteps.** `Humanoid.FloorMaterial` reports the `Enum.Material` under the humanoid, works with parts and terrain, and is `Air` when nothing is underfoot (Docs). Time steps from walk and run animation markers (`AnimationTrack:GetMarkerReachedSignal`) rather than a fixed timer, and play nothing on `Air` (Unverified). Use 4 to 6 variations per material, a non-repeating picker and a small pitch spread.

```luau
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AudioMix = require(ReplicatedStorage.Shared.AudioMix)

local sets: { [Enum.Material]: { players: { AudioPlayer }, picker: AudioMix.Picker } } = {}
local random = Random.new()

local function register(material: Enum.Material, players: { AudioPlayer })
	sets[material] = { players = players, picker = AudioMix.newPicker(#players, { avoid = 2 }) }
end

local function step(humanoid: Humanoid)
	local set = sets[humanoid.FloorMaterial]
	if set == nil then
		return
	end
	local voice = set.players[set.picker:next()]
	voice.PlaybackSpeed = AudioMix.semitonesToSpeed(random:NextNumber(-1, 1))
	voice.TimePosition = 0
	voice:Play()
end
```

## Performance and cleanup

- The audio and performance docs state no cap on simultaneous sounds; budget voices yourself (Unverified starting budget: 24 to 32 audible one-shots, 1 per action per actor, oldest or quietest stolen first, warnings never stolen). Check the **Sounds** memory label under PlaceMemory in the Developer Console (Docs).
- Load audio per area or mode rather than all at once; audio files can be a surprising share of client memory (Docs). Keep large audio out of `ReplicatedStorage` until a player needs it (Docs).
- Pool frequent cues: a few `AudioPlayer`s per cue wired once, reused round-robin, instead of creating a player, emitter and two wires per shot (Unverified).
- Destroy one-shots from their owner. `AudioPlayer.Ended` and `Sound.Ended` do not fire for looping audio or an early stop (Docs); watch `IsPlaying`, or for Sounds the `Stopped` event.
- `Sound.PlayOnRemove` plays the sound when it or an ancestor is destroyed or parented to nil, and `Played` does not fire in that case (Docs). Use it for a fire-and-forget legacy sound on a part about to be removed, and never on pooled Sounds.
- `SoundService.RespectFilteringEnabled` defaults to `true`, so a legacy Sound played from a LocalScript is heard only on that client (Docs).

## Assets and permissions

- Imports must be a single track in `.mp3`, `.ogg`, `.wav` or `.flac`, at most 48 kHz, mono, stereo, 3.0 or 5.1; ID-verified creators can import 2,000 audio assets per 30 days and unverified creators 100 (Docs).
- Upload through the Asset Manager, Creator Dashboard or Open Cloud; files must be less than 20 MB in size and 7 minutes in duration (Docs). Split longer music into sections and loop regions.
- You must hold the rights to imported audio (Docs). Record source, license and owner per asset in the cue sheet. Roblox auto-classifies uploads as sound effects or songs; only eligible songs can appear on the game page (Docs).
- Imported audio starts private: you are initially the only one who can use it, and you grant friends, groups and experiences through asset privacy (Docs). Restricted assets must be explicitly granted before they are audible at runtime, and a game grant cannot be revoked (Docs). The account Asset Privacy setting does not change audio defaults, so it is never the reason audio fails to load (Docs).
- A group game should play group-owned audio; test a published server, not only Studio, before shipping a new asset (Unverified).

## Accessibility

- Never carry information only by sound; hearing-impaired players and anyone with volume off will miss events conveyed only with sound (Docs). Pair every gameplay-critical cue with a visual: an icon, a screen-edge direction marker driven by `GetAudibilityFor`, or a caption line.
- Captions (Unverified): label speaker and sound (`[Footsteps behind you]`), keep them on screen at least 1.5 s, and let players turn them on in settings. Caption only gameplay-relevant sounds.
- Provide separate volume categories (above) and a mono or reduced-intensity option if your mix relies on panning (Unverified). `AudioTextToSpeech` and `AudioSpeechToText` are available for spoken prompts and voice commands (Docs).

## Acceptance criteria

| Check | Pass condition (Unverified thresholds) |
| --- | --- |
| Clipping | Master `AudioAnalyzer` peak never pins at full scale during the densest moment (boss, 10-player fight); limiter reduction under 3 dB on average |
| Masking | Each warning cue stays identifiable with music, ambience and combat at full volume on phone speakers |
| Loudness | Every UI sound within a 3 dB band of the others; category levels match the design table after a 10-minute session |
| Repetition | No identical footstep or impact sample twice in a row; ambience one-shots never repeat within 20 s |
| Settings | Each slider at 0 silences only its category; values persist across rejoin; ducking returns to the slider value |
| Spatial | Sources pan and attenuate correctly from the real camera; no abrupt cutoff at max distance; nothing audible through solid walls where design forbids it |
| Cleanup | Playing-voice count and Sounds memory return to baseline after 5 minutes of play and a respawn; no orphaned Wire, emitter or player |
| Failure | A missing, private or slow asset leaves gameplay and other audio unaffected |
| Accessibility | Every critical event remains readable with audio muted |

Common failures: stacked identical one-shots that clip or phase (cap voices per cue); music or ambience beds masking speech (duck or EQ); one sample per action causing fatigue (picker plus pitch spread); `Ended`-only cleanup leaking looped or stopped players; a default listener bypassing the custom buses; slider and duck tweens fighting on one fader; Studio-only testing of permission-restricted assets.

## Reference module

[`AudioMix`](../../../../roblox/src/shared/AudioMix.luau) provides decibel and gain conversion, semitone-to-speed conversion, equal-power crossfade gains, intensity-driven layer gains and a variation picker that never repeats within its avoid window. Specs: `roblox/tests/unit/AudioMix.spec.luau`. It is pure math; the engine behavior of the graph above still needs a Studio check.

Sources: [Audio](https://create.roblox.com/docs/audio), [Audio objects](https://create.roblox.com/docs/audio/objects), [Audio effects](https://create.roblox.com/docs/audio/effects), [Audio assets](https://create.roblox.com/docs/audio/assets), [Sound objects](https://create.roblox.com/docs/sound/objects), [Sound groups](https://create.roblox.com/docs/sound/groups), [AudioEmitter](https://create.roblox.com/docs/reference/engine/classes/AudioEmitter), [AudioListener](https://create.roblox.com/docs/reference/engine/classes/AudioListener), [AudioCompressor](https://create.roblox.com/docs/reference/engine/classes/AudioCompressor), [AudioAnalyzer](https://create.roblox.com/docs/reference/engine/classes/AudioAnalyzer), [AudioDeviceOutput](https://create.roblox.com/docs/reference/engine/classes/AudioDeviceOutput), [Wire](https://create.roblox.com/docs/reference/engine/classes/Wire), [SoundService](https://create.roblox.com/docs/reference/engine/classes/SoundService), [Sound](https://create.roblox.com/docs/reference/engine/classes/Sound), [ContentProvider](https://create.roblox.com/docs/reference/engine/classes/ContentProvider), [Humanoid](https://create.roblox.com/docs/reference/engine/classes/Humanoid), [Asset privacy](https://create.roblox.com/docs/projects/assets/privacy), [Improve performance](https://create.roblox.com/docs/performance-optimization/improve), [Accessibility](https://create.roblox.com/docs/production/publishing/accessibility).
