# Game Design Seminar Notes

**Seminar date shown in source image:** July 21, 2027  
**Topic:** Roblox game design, onboarding, UI readability, progression, retention, and game-specific critique

> These notes consolidate the important design feedback from the seminar image and transcript. Repetition, jokes, moderation discussion, and unrelated stream chatter were removed.

---

## Core Design Principles

### 1. The first-time player experience must work without heavy text

Tutorial text can help, but the game should remain understandable when that text is removed. Test onboarding with a player who has never seen the game before and temporarily disable every tutorial sentence. If that player cannot determine what to do, the underlying visual guidance and interaction design are not clear enough.

Use short instructions that explain an immediate action. Avoid lengthy narrative text that does not tell the player what action to take or why it matters.

A useful tutorial should establish clear cause and effect:

- The player performs one action.
- The world visibly changes.
- The player understands what the action accomplished.
- The same interaction pattern remains consistent later.

Do not teach that a computer creates purchase buttons during the tutorial and then make the same computer behave as a completely different upgrade menu afterward. The tutorial must match the real game.

### 2. Do not move players between unnecessary tutorial steps

Avoid making a new player walk to one location only to immediately redirect them somewhere else. Every tutorial movement should reveal something necessary, teach a mechanic, or create anticipation. Unnecessary walking adds friction and confusion.

Spawn the player close to the first meaningful interaction whenever possible.

### 3. Explain why the player should care

Many tutorials explain only what to click. Strong onboarding also establishes the purpose behind the action.

The player should quickly understand:

- What the main goal is.
- What they are working toward.
- What they gain from completing the loop.
- What improves when they progress.
- What failure or success means.

A sequence such as “generate power, claim power, launch missile, earn credits” is not compelling unless the player understands what credits unlock and what larger goal the missile contributes toward.

### 4. Keep interaction rules consistent

Once the game teaches a method for completing a category of action, continue using that method.

For example, if purchases are made by stepping on buttons, avoid suddenly requiring a proximity prompt for another purchase without a strong reason. Every additional interaction style increases cognitive load.

Complexity is only justified when it creates meaningful strategy, expression, or depth. Complexity that merely changes how the player clicks something creates friction without adding value.

### 5. UI must be readable at a glance

Players, especially younger Roblox players and mobile users, often leave when a screen appears complicated. A UI can contain only a few actual functions and still feel overwhelming when every element has similar size, spacing, emphasis, and visual weight.

Important UI rules:

- Establish a clear hierarchy between titles, values, descriptions, and buttons.
- Make the primary action visually dominant.
- Reduce simultaneous menus and labels.
- Avoid opening a popup immediately after a player joins.
- Avoid stacking multiple monetization or reward popups.
- Verify that all important text is readable on mobile.
- Keep critical instructions visible and large enough to notice.
- Use contrast strong enough that buttons are obviously interactive.
- Do not let Roblox's top bar cover essential interface elements.

Review successful games in the same genre to study spacing, font sizing, menu structure, and information hierarchy. The goal is not to copy their art, but to learn proven readability patterns.

### 6. Remove features that are not helping the core game

Do not respond to weak performance by automatically adding more features. First determine which systems are unnecessary, confusing, or disconnected from the core loop.

Every visible map object, menu, quest, shop, currency, reward, and monetization prompt should answer this question:

> Is this relevant to what the player is trying to do right now?

If not, remove it, delay it, or place it behind a later progression step.

### 7. Reveal progression immediately

A game may have many weapons, upgrades, characters, or unlocks, but those systems provide no retention benefit if new players do not know they exist.

The first session should clearly reveal:

- The next unlock.
- How close the player is to earning it.
- How it changes gameplay.
- Where it can be equipped or purchased.

The first reward should arrive quickly. Requiring five eliminations before the first visible weapon unlock may be too slow; one or two eliminations can teach the progression system earlier.

### 8. Let lobby spaces serve a clear purpose

A lobby should provide a calm space for players to understand progression, equip items, browse unlocks, form parties, or prepare for the next match. Continuous combat in the lobby prevents new players from understanding shops and systems.

For round-based games, add a lightweight activity such as an obby only when it reduces dead time without distracting from the game.

Do not create rounds simply to create a place for game passes. Monetization can be integrated through UI or progression without forcing an unnecessary round structure.

### 9. Moment-to-moment gameplay needs long-term depth

A strong core action may be satisfying for thirty seconds but still fail to retain players if the entire experience is revealed immediately.

Long-term depth can come from:

- Distinct weapons or abilities.
- Events that alter the arena.
- New tactical choices.
- Clear collection or mastery goals.
- Multiple objectives.
- Player expression and customization.
- Gradually introduced mechanics.

Do not confuse a large quantity of content with depth. Thirty nearly interchangeable weapons are weaker than a smaller set with clear strategic differences.

### 10. Reuse proven mechanics where appropriate

Developers do not need to reinvent every interaction. Proven structures from successful games can reduce confusion, especially for inventory, equipping, progression, and arena flow.

Use familiar mechanics as a foundation, then differentiate through the fantasy, level design, abilities, audiovisual feedback, and progression structure.

### 11. Satisfying feedback matters

Physics, sound effects, VFX, animation, and clear hit reactions can carry a simple concept. Important actions should feel consequential.

Examples include:

- Strong impact sounds when a player is knocked off a train.
- Clear audiovisual confirmation when an item merges.
- Visible health or damage feedback when hunting another player.
- Distinct sounds during rolling, upgrading, purchasing, or opening rewards.
- Server-wide comedic elimination sounds when appropriate to the tone.

Feedback must also communicate state. A player should know whether a hit connected, how close an enemy is to defeat, what was earned, and where the reward went.

### 12. Mobile usability must be tested directly

Do not assume a PC experience transfers cleanly to mobile. Check:

- Text size.
- Button size and placement.
- Camera controls.
- Aiming assistance.
- Whether weapons automatically equip after respawn.
- Whether menus cover gameplay.
- Whether the player understands touch interactions without a cursor.

A small issue, such as requiring the player to re-equip fists after every respawn, can make the game appear broken on mobile.

### 13. Social design matters on Roblox

Roblox is a social platform. A game that functions identically as a single-player experience may be missing an important source of retention and discovery.

Potential social systems include:

- Shared competition.
- Spectating.
- Visible player progress.
- Trading or showing collections.
- Cooperative goals.
- Server-wide events.
- Group rounds or shared tables.
- Player-generated moments worth discussing or sharing.

Social features should support the core loop rather than exist as disconnected decoration.

### 14. Avoid immediate or aggressive monetization

Do not show a Robux purchase prompt before the player understands or enjoys the game. Multiple popups in succession are especially damaging.

A starter offer should appear only after the player experiences enough value to understand the purchase. Low-cost introductory offers may convert better than a relatively expensive package shown immediately, but the more important issue is timing and relevance.

Monetization should feel like an optional enhancement, not an interruption.

### 15. Genre timing and differentiation matter

Entering a saturated trend late is dangerous. When many games use the same rolling system, UI structure, template, and theme, a new game must either be among the first or clearly be the best-executed version.

A simple theme swap is not enough. The game needs a meaningful advantage in at least one area:

- Stronger fantasy.
- Better progression.
- More polished presentation.
- More social gameplay.
- A distinct mechanic.
- Better content depth.
- Better onboarding and retention.

Player fatigue is real. A familiar loop can still work, but only when the implementation gives players a reason to choose it over established alternatives.

### 16. Do not use stolen assets or overly derivative branding

Using another game's logo, interface, lobby design, or recognizable assets creates legal, platform, and trust risks. A disclaimer that assets were not stolen does not matter when the presentation visibly copies another game.

Originality also affects player perception. Even when a mechanic is inspired by another game, the branding, art direction, UI, map, and content should be recognizably distinct.

### 17. Validate performance with player behavior, not assumptions

There is no secret way to “hit the algorithm.” Research the genre, identify demand, launch with a clear concept, then use early statistics to determine where players leave and whether the project deserves continued investment.

Useful areas to test include:

- Click-through rate and thumbnail performance.
- Tutorial completion.
- First-session length.
- Time to first reward.
- Return rate.
- Mobile versus desktop behavior.
- Where players close menus or leave.
- Whether players discover progression systems.

A/B testing is preferable when possible, especially for onboarding, tutorial text, unlock timing, and UI changes.

---

## Game-Specific Review Notes

## Game 1 — Robo Kitchen Tycoon

### Strengths

- Strong art direction and appealing visual assets.
- Arrows provided useful directional guidance.
- The tycoon/simulator loop had a workable foundation.
- Appliances could provide a useful progression layer.

### Problems

- The onboarding text was too long and did not clearly explain the player's action or motivation.
- The tutorial made the player walk to unnecessary locations.
- Some text described visible facts instead of teaching mechanics.
- The computer behaved differently in the tutorial than it did during normal play.
- The tutorial lacked clear cause and effect.
- Purchasing methods were inconsistent: some purchases used floor buttons while others used proximity prompts.
- The upgrade UI lacked strong information hierarchy and could overwhelm players.

### Recommended changes

- Test the tutorial with all text disabled.
- Begin with the first meaningful interaction instead of introductory narrative.
- Ensure every tutorial action matches the recurring gameplay system.
- Standardize purchase interactions.
- Simplify the upgrade UI and make it readable at a glance.
- Study successful tycoon upgrade menus for hierarchy and spacing.

---

## Game 2 — Push People Off Trains

### Strengths

- The title communicates an immediate and appealing core fantasy.
- Knocking players off a moving train was satisfying.
- The physics-based combat had strong moment-to-moment potential.
- The concept could support a simple, highly replayable PvP game.

### Problems

- Players respawned immediately without a clear sense of winning, losing, or match stakes.
- The complete experience appeared to be revealed within roughly thirty seconds.
- The long-term weapon progression was not visible enough.
- The lobby remained dangerous, making it difficult to browse upgrades or understand progression.
- The round timer and round structure did not appear necessary because eliminations and weapons persisted.
- Requiring five knockouts before the first weapon could be too slow.
- Players had to re-equip their fists after respawning.
- A large number of weapons could become cluttered if handled through the default hotbar.

### Recommended changes

- Consider a continuous free-for-all arena rather than rounds.
- Use the elevated lobby as a safe preparation area, then let players jump onto the train.
- Add arena events such as meteors, large NPC hazards, or environmental changes.
- Reveal the first weapon after one or two eliminations.
- Use a dedicated weapon-selection UI and equip only one weapon at a time.
- Automatically re-equip the player's selected weapon after respawn.
- Add stronger elimination sounds and impact feedback.
- Study the progression and equipment flow of established arena games such as Slap Battles.

---

## Game 3 — Doors Tower Defense

### Strengths

- The lighting and environment had some visual appeal.

### Problems

- The game appeared broken during the review.
- Players could not reliably equip or place towers.
- Major visual elements, branding, UI, and lobby design appeared heavily derived from Doors.
- The use of recognizable copied material creates legal and platform risk.

### Recommended changes

- Make the basic tower-defense loop functional before further review.
- Replace copied branding, UI, logos, and assets with an original identity.
- Test the complete new-player flow from joining to placing the first tower.

---

## Game 4 — Who Is This

### Strengths

- The central concept was viewed as a potentially strong interpretation of a Guess Who-style game.
- The underlying mechanic could be worth revisiting after technical and presentation improvements.

### Problems

- The player was greeted with too many UI frames and an immediate popup.
- The map contained excessive decorative and functional clutter.
- The tutorial arrow behaved incorrectly.
- Players could become frozen or forced into unclear interactions.
- Monetization, daily rewards, quests, troll menus, and other systems competed with the actual game.
- The UI was visually busy and difficult to parse.

### Recommended changes

- Remove features rather than add more.
- Keep only UI and map elements relevant to the current match.
- Delay rewards, shops, and monetization until after the player understands the game.
- Repair the tutorial flow and directional arrow.
- Preserve the core guessing concept while rebuilding the surrounding presentation.

---

## Game 5 — My Nuclear Base

### Strengths

- The initial interaction of tapping, generating, and claiming resources had potential.
- The basic concept of powering a base and launching missiles could support a clear simulation loop.
- The first-game effort was considered promising.

### Problems

- The tutorial involved too much walking and too many menus.
- Players could follow instructions without understanding what the systems accomplished.
- The game explained how to launch a missile but not why launching one mattered.
- Power, missiles, credits, tests, reactors, and upgrades were introduced too quickly.
- The loop was simple underneath but became obscured by excessive systems.
- Some UI buttons had weak contrast and were not obviously interactive.

### Recommended changes

- Simplify the loop to a small number of clearly connected actions.
- Introduce one system at a time.
- Give missile launches a visible target and a larger progression purpose.
- Consider enemy NPC bases with health, destruction rewards, and increasingly difficult targets.
- Make the next goal visually obvious.
- Improve button contrast and reduce menu count.

---

## Game 6 — Roll for Squishies

### Strengths

- Soft-body squishy presentation could be visually appealing.

### Problems

- After rolling, the player did not know where the squishy went or how to equip it.
- The game provided insufficient onboarding.
- Players could leave before finding the backpack or understanding the next step.
- The rolling structure closely resembled existing RNG templates and lacked differentiation.
- The trend was considered saturated and vulnerable to player fatigue.

### Recommended changes

- Immediately show where the rolled item goes.
- Provide a visible equip button or automatically equip the first reward.
- Add a short, interactive first-use tutorial.
- Differentiate the game with a mechanic beyond rolling and collecting.
- Avoid relying on a template-driven presentation that players have already seen repeatedly.

---

## Fish or Seek

### Strengths

- Strong underwater hide-and-seek fantasy.
- Clear on-screen control guide.
- Good UI, fonts, icons, lobby presentation, and visual identity.
- The harpoon role was engaging, especially in first person.
- Destructible caves and environmental physics supported the hunter role.
- Random fish sizes created interesting advantages and disadvantages.
- Mobile aim assistance automatically fired when targeting fish.
- The concept occupied a recognizable genre while offering a distinctive underwater variation.

### Problems

- New fish players did not immediately understand what was damaging them.
- Harpoon projectiles and threats were not readable enough.
- Playing as a fish was less engaging than playing as the hunter.
- The hunter lacked clear feedback about fish health.
- A single hunter may be overwhelmed in a large server.
- Waiting between rounds could create dead time.

### Recommended changes

- Make harpoon projectiles larger, clearer, or outlined.
- Add readable hit feedback and consider fish health bars.
- Give fish secondary objectives, such as collecting pearls or completing tasks.
- Let fish tasks weaken, distract, blind, or delay the hunter.
- Add hiding interactions with coral, grass, or environmental objects.
- Consider alternate fish abilities, such as an ink effect that blinds the hunter.
- Scale hunter count based on player count, such as one hunter per eight fish.
- Add a lobby activity to reduce downtime.
- Consider an alternate win condition besides simply surviving.

---

## Okay / Plinko-Style Rolling Game

### Strengths

- Good UI, VFX, sound effects, and onboarding polish.
- The abduction and audiovisual presentation contained interesting moments.

### Problems

- The Plinko-like multiplier structure could create Roblox policy or discoverability risk because it resembles gambling.
- The game was essentially single-player on a social platform.
- Progression and upgrades were not always clear.
- The concept itself was considered the primary weakness, not just the execution.

### Recommended changes

- Verify platform policy before continuing with chance-based multiplier mechanics.
- Remove losing multipliers and avoid gambling framing if retaining the concept.
- Add meaningful social play rather than merely placing players in the same server.
- Clarify upgrades and progression.
- Consider whether the core concept is strong enough to justify continued development.

---

## Additional Rolling / Dumpling Game

### Problems

- The player received multiple purchase popups immediately after joining.
- The starter package appeared before the player had experienced the game.
- The game entered an already crowded rolling/RNG niche.
- Its mechanics and presentation were not sufficiently distinct from competitors.

### Recommended changes

- Remove immediate purchase prompts.
- Let the player experience the core loop before presenting monetization.
- Do not rely on rolling plus an AFK factory as the entire experience.
- Either create a substantial differentiator or reconsider the concept.

---

## Merge-and-Race Car Game

### Strengths

- Merging cars created curiosity and satisfying visual progression.
- Rapid consecutive merges, VFX, and upgraded car reveals felt rewarding.
- The core mechanic had expandable depth because players wanted to discover the next vehicle.
- The race component provided potential purpose beyond collecting.

### Problems

- The player did not immediately realize that cars were racing.
- The social component was weak or missing.
- Selling and other interactions needed stronger feedback.
- Repeated Robux prompts disrupted the experience.

### Recommended changes

- Communicate the racing system much earlier.
- Make race outcomes and rewards more visible.
- Add meaningful player-to-player comparison or competition.
- Strengthen selling feedback.
- Reduce monetization interruptions.

---

## Nail It

### Strengths

- The central idea of winning minigames to drive a nail into a table was understandable and distinctive.
- Cutscenes and music added energy.
- The game supported different player counts.
- Several minigames were based on recognizable arcade or board-game interactions.

### Problems

- The AI-assisted UI looked generic and reduced visual identity.
- Players could become confused because each minigame had different controls and objectives.
- Some instructions were small, unclear, unfinished, or broken.
- Certain minigames malfunctioned or skipped phases.
- Match progress and nail status were not visible consistently.
- The nail-driving phase could make rounds feel too long.
- Multiple separate tables could fragment the server population.
- Some screen elements overlapped Roblox's top bar.

### Recommended changes

- Replace or heavily redesign the generic UI.
- Keep the match-status indicator visible at all times.
- Make every minigame's objective and controls immediately readable.
- Fix broken minigames before adding more.
- Shorten the number of successful hits needed to finish a nail.
- Consider one large shared table per server, with an optional one-versus-one mode.
- Ensure UI respects safe areas and does not overlap the Roblox top bar.
- Test every minigame on mobile.

---

## Practical Review Checklist

Use this checklist before launching or updating a Roblox game.

### First 30 seconds

- Can a new player identify the main action without reading a paragraph?
- Is the first objective visible?
- Is the first reward earned quickly?
- Does the tutorial match normal gameplay?
- Is there any unnecessary walking?
- Does the game avoid immediate purchase popups?

### Core loop

- Can the loop be explained in one sentence?
- Does each action create a visible result?
- Does the player understand why the loop matters?
- Is there a larger goal beyond repeating the action?
- Is the experience still interesting after the first minute?

### UI and controls

- Is the main action visually dominant?
- Can the interface be read on mobile?
- Are buttons obviously interactive?
- Are instructions large enough and positioned correctly?
- Are there too many currencies, menus, or simultaneous systems?
- Does equipment remain selected after respawn?

### Progression and retention

- Does the player see the next unlock?
- Is progress toward it visible?
- Does the first unlock arrive early enough?
- Are later upgrades meaningfully different?
- Is there an objective during downtime?
- Does the game support social comparison or interaction?

### Polish and trust

- Are hit, purchase, merge, reward, and elimination effects satisfying?
- Are assets and branding original?
- Are all core systems functional before promotion?
- Has the game been tested by players unfamiliar with it?
- Have onboarding and UI alternatives been A/B tested where possible?

---

## Highest-Priority Takeaways

1. Make the game understandable without relying on tutorial paragraphs.
2. Teach mechanics through consistent cause and effect.
3. Show the player's larger goal and next reward immediately.
4. Reduce UI, feature, and monetization clutter.
5. Preserve a calm place for players to understand progression.
6. Make the first reward fast and the long-term progression visible.
7. Test mobile directly rather than assuming it works.
8. Add depth after proving the core loop, not before.
9. Differentiate from saturated templates and trends.
10. Use player behavior and retention data to decide what to improve.
