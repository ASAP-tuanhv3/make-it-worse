# Claude Code Prompt — BUILD A MONSTER... THEN RUN! Playable Prototype

You are responsible for turning the following game-design brief into a complete playable Roblox prototype.

You have full authority over:

- Technical architecture
- File and folder structure
- Roblox framework or libraries
- Client/server organization
- Networking
- State management
- Asset generation
- Implementation details

Inspect the existing repository, choose the architecture that best fits it, and build the game.

Do not stop after writing a plan. Do not return only sample code. Implement the complete playable prototype in the repository.

If an EDD document is included in the repository, use it as additional context. This prompt is the final authority for prototype scope.

Do not implement any Emberdrift, raft, Fuel, Module, gathering, minion-defense, or day/night systems.

---

# 1. Game Identity

**Working title:** BUILD A MONSTER... THEN RUN!

**Genre:** Social Survival / Modular Monster Party Game

**Platform:** Roblox, mobile-first

**Players:** 1–4

**Core fantasy:**

> We created the monster that is now hunting us.

Players do not fight or kill the monster.

Instead, the entire group publicly chooses powers to attach to it. Every selected power changes the monster’s physical appearance and adds a new attack.

After each Mutation is attached, the players must survive the consequence of their own choice.

The monster keeps all previously installed Mutations, becoming visibly stranger and more dangerous as the run continues.

---

# 2. Prototype Question

The prototype exists to answer one question:

> After choosing a Mutation and surviving its consequence, does the player want to attach one more Mutation to the monster?

Every feature must support this question.

Do not add progression, rewards, shops, quests, cosmetics, content systems, or extra mechanics to compensate for a weak core loop.

---

# 3. Non-Negotiable Design Principles

## You Caused This

Every important threat must be traceable to a visible player choice.

The game must clearly show:

- What Mutation was selected
- Who voted for it
- Where the part attached
- What attack the part created
- What Mutation hit or captured a player

## Readable Chaos

The game may become hectic, but it must not feel random.

Every attack needs:

- A recognizable monster animation
- A visible world-space telegraph
- Enough time to react
- One clear response
- A short recovery period
- Clear cause-of-hit feedback

## One More Mutation

Every completed round should create curiosity about what the monster will become next.

The strongest replay motivation is not a reward. It is:

> What happens when we attach another part?

## Shared Story

The group creates one monster together, but every player must understand their own vote, damage, survival state, and contribution.

The social tone should create playful blame and funny stories, not persistent punishment or toxic rankings.

---

# 4. Target Player Experience

Within the first 10 seconds, the player should be choosing what power the monster receives.

Within the first 20 seconds, the player should:

1. See the winning Mutation.
2. See the corresponding part attach to the monster.
3. See who selected it.
4. Experience the attack created by that part.

The prototype should require almost no explanation.

A new player should naturally understand:

> I chose this part.  
> The part changed the monster.  
> That part created this attack.  
> Now I must survive it.

---

# 5. Complete Prototype Scope

Build only:

- One compact Test Lab arena
- One Core Monster
- One to four players
- Two Mutation rounds
- Three playable Mutations
- Public voting
- Visible monster assembly
- Two survival rounds
- Player Integrity
- Captured spectating
- Round revival
- Final monster reveal
- Play Again

The three Mutations are:

- Laser Eye
- Rocket Legs
- Bomb Belly

The prototype should use simple greybox geometry and placeholder effects where necessary.

The game must remain understandable and enjoyable without production art.

---

# 6. Run Structure

Target total run length:

> Approximately 100–125 seconds

The complete run follows this sequence:

## Opening

Players appear directly inside the Test Lab.

The Core Monster is immediately visible inside a cage, containment area, or central assembly position.

Show:

> CHOOSE WHAT WILL CHASE YOU

Do not begin with:

- A lobby tour
- Dialogue
- A shop
- A daily reward
- A tutorial window
- A loading-room activity
- A long cinematic

The first vote should open almost immediately.

---

## Mutation Vote 1

Duration:

> Approximately 6 seconds

Offer exactly:

- Laser Eye
- Rocket Legs

Each card should clearly communicate:

- Mutation name
- Large silhouette or icon
- Action verb
- Danger stars
- Simple counterplay
- Which players voted for it

Suggested card language:

### Laser Eye

**SWEEP**

> MOVE TO THE SAFE SIDE

### Rocket Legs

**DASH**

> GET OUT OF THE LANE

Players may change their vote until the vote locks.

A solo player should be able to confirm quickly rather than waiting unnecessarily.

If nobody votes, an in-world Professor or automatic lab system selects the lower-Danger option.

If voting is tied, use a simple clearly communicated tie rule.

All players who voted for the winning card should receive visible attribution.

---

## Assembly Reveal 1

Duration:

> Approximately 2 seconds

The selected part physically attaches to the Core Monster.

The monster’s silhouette must visibly change.

Show a short contributor callout:

> LINH MADE IT WORSE: LASER EYE

For multiple winning voters:

> LINH +2 MADE IT WORSE: LASER EYE

The monster performs a harmless micro-preview of the new ability.

Examples:

- Laser Eye briefly charges.
- Rocket Legs briefly ignite.
- Bomb Belly hatch briefly opens.

The preview should build anticipation without damaging players.

---

## Survival Round 1

Duration:

> Approximately 30 seconds

The newly selected Mutation must perform the first attack.

Its first telegraph should begin within approximately four seconds of the survival round starting.

Players survive using only:

- Movement
- Jump
- Positioning
- Reading the monster

There are no player weapons and no boss health bar.

If at least one player remains active when the timer ends, the group clears the round.

If all players are Captured, the run ends immediately.

---

## Debrief

Duration:

> Approximately 4 seconds

When the group survives, show:

> YOU SURVIVED YOUR IDEA

If only one player remained active, briefly recognize them as the last survivor.

All Captured players return.

All players regain full Integrity.

The monster keeps its installed Mutation.

Immediately begin the next vote.

---

## Mutation Vote 2

Duration:

> Approximately 6 seconds

Round 2 offers:

- Bomb Belly
- The Mutation that was not selected during Round 1

Examples:

If Round 1 selected Laser Eye:

> Bomb Belly versus Rocket Legs

If Round 1 selected Rocket Legs:

> Bomb Belly versus Laser Eye

Do not offer an already installed Mutation.

---

## Assembly Reveal 2

Duration:

> Approximately 2 seconds

Attach the second selected part.

The monster must visibly retain its first part.

Both Mutations should be readable from normal gameplay distance.

Show contributor attribution again.

The newly attached part performs a harmless preview.

---

## Survival Round 2

Duration:

> Approximately 45 seconds

The newly attached Mutation attacks first.

After that, the monster alternates between its two installed attacks.

The player should clearly feel:

> This is the same monster from Round 1, but now it has another problem attached to it.

Only one major attack may demand an urgent response at a time.

Do not overlap two primary telegraphs.

Do not create unavoidable combinations.

The round ends when:

- The timer expires with at least one active player, or
- All players become Captured

---

## Result

Duration:

> Approximately 10–12 seconds

Move the camera to clearly show the complete monster.

The Result should display:

- Clear or fail
- Full monster with both installed parts
- Mutation names
- Contributors for each Mutation
- Total Danger
- Last survivor, when relevant
- Run duration
- Large Play Again button

Clear title:

> YOU SURVIVED YOUR IDEA

Failure title:

> THE MONSTER YOU BUILT WON

Primary button:

> MAKE IT WORSE AGAIN

The replay button must be the most prominent action.

Do not interrupt Result with a shop, purchase prompt, progression menu, or reward claim.

Starting another run must fully reset the monster, players, arena hazards, UI, and camera.

---

# 7. Core Monster Design

The Core Monster should be recognizable even before any parts are attached.

Use a simple spooky-goofy design rather than realistic horror.

It should have:

- A large central body
- A readable face
- Short default limbs
- Exaggerated proportions
- A clear head area
- A clear leg area
- A clear body or belly area

Mutation attachment locations:

- Laser Eye attaches to the head
- Rocket Legs attach to the legs
- Bomb Belly attaches to the torso

Each part must be oversized enough to change the silhouette from normal gameplay distance.

The player should be able to look at the monster and identify its installed attacks without opening a menu.

The monster should not continuously chase players using general pathfinding.

Instead, it should remain visible around the arena and use deliberate, authored attack movements.

It may reposition between several clear locations surrounding the arena.

The monster exists to perform readable attacks, not to behave like a normal chasing NPC.

---

# 8. Arena Design

Build one compact Test Lab arena.

Suggested scale:

> Approximately 64 × 64 studs

The arena should include:

- Clear walkable boundaries
- Several safe player spawn positions
- Four monster positions around the outside
- Two small symmetric cover objects
- Lab Jars for Captured players
- A dedicated Result camera position
- A visible containment or assembly area

The layout should be simple enough to understand immediately.

Do not create:

- A maze
- Multiple floors
- Complex platforming
- Narrow corridors
- Hidden safe areas
- Large travel distances

The arena should provide enough open space to read Laser, Rocket, and Bomb attacks.

Cover may help positioning but must not completely invalidate an attack.

The monster should remain visible from most of the arena.

---

# 9. Player Survival Rules

Each player begins with:

> 3 Integrity

Every valid major hit removes:

> 1 Integrity

After being hit, the player receives approximately:

> 1.25 seconds of protection

A single attack must not repeatedly remove multiple Integrity from the same player.

Danger may change:

- Attack frequency
- Telegraph pressure
- Area size
- Presentation

Danger must not increase damage into a one-shot.

## Captured State

At zero Integrity:

- The player becomes Captured.
- They can no longer affect the survival round.
- They move into a visible Lab Jar or observation position.
- Their camera follows an active player.
- They may switch between active players.
- They see what captured them.

Show:

> CAPTURED BY LASER EYE

Also show:

> SURVIVE THE ROUND TO RETURN

If the round is cleared, every Captured player returns with full Integrity.

If every player is Captured, the run fails immediately.

## Falling

Falling outside the arena should:

- Remove one Integrity
- Return the player to a safe position
- Not automatically eliminate them unless that hit reduces Integrity to zero

## Player Interaction

Players must not be able to push, trap, or body-block one another.

---

# 10. Monster Attack Rules

The monster follows a simple rhythm:

> Anticipation → Telegraph → Execute → Recovery

Hard design rules:

1. Only one Primary Attack may be telegraphing or executing at a time.
2. The newest Mutation attacks first after being attached.
3. With two installed Mutations, do not repeat the same attack twice in a row.
4. Give players a short recovery window between urgent attacks.
5. Every attack must leave a valid escape route.
6. No attack may cover the entire arena.
7. No attack may begin directly on a player spawn.
8. No attack may target Captured players.
9. No attack may demand two contradictory reactions at the same time.
10. The monster’s default body contact does not damage players.
11. Every hit must display its Mutation name.
12. Telegraphs must remain readable without relying only on color.

The intended feeling is:

> Chaotic, but fair enough that players understand what they should have done.

---

# 11. Mutation Design

All values below are starting points. Adjust them only when necessary to preserve readability and pacing.

## Laser Eye

**Attachment:** Head  
**Danger:** 1 star  
**Action:** SWEEP

### Visual

Attach one oversized glowing eye or eye cannon to the monster’s head.

The monster turns or charges the eye before firing.

### Telegraph

Show a large wedge representing the upcoming sweep.

Target starting values:

- Approximately 90-degree sweep area
- Approximately 1.4-second telegraph
- Slightly longer telegraph on the player’s first exposure

The direction of the upcoming sweep must be obvious.

### Attack

A laser sweeps from one side of the wedge to the other over approximately 1.2 seconds.

A player may lose only one Integrity from one sweep.

### Counterplay

> Move toward the trailing safe side.

At least a meaningful portion of the arena must remain outside the sweep.

### Hit feedback

> HIT BY LASER EYE

---

## Rocket Legs

**Attachment:** Legs  
**Danger:** 2 stars  
**Action:** DASH

### Visual

Attach two oversized rocket boosters to the monster’s legs.

Before dashing, the monster crouches and the rockets ignite.

### Telegraph

Show a long rectangular lane with directional arrows.

Target starting values:

- Approximately 10 studs wide
- Approximately 1.3-second telegraph
- Clear start and destination positions

### Attack

The monster dashes rapidly through the marked lane.

Target dash time:

> Approximately 0.7 seconds

After reaching the destination, the monster has a visible recovery or wall-stun moment.

### Counterplay

> Move perpendicular to the marked lane.

The lane must not block every escape route.

A player may lose only one Integrity from one dash.

### Hit feedback

> HIT BY ROCKET LEGS

---

## Bomb Belly

**Attachment:** Torso  
**Danger:** 2 stars  
**Action:** DROP

### Visual

Attach a large bomb container, belly hatch, or explosive chamber to the monster’s torso.

Before attacking, the hatch opens and bombs prepare to drop.

### Telegraph

Place marked circles on the arena floor.

Target starting values:

- One marker in solo
- Up to two markers with multiple active players
- Approximately 8-stud radius
- Approximately 1.6-second fuse

Once placed, the marker stays in position and does not follow the player.

### Attack

The marked area explodes when the fuse ends.

A player may lose only one Integrity from the attack.

### Counterplay

> Leave the marked area before it explodes.

The attack must not require frame-perfect jumping.

Bomb markers should not overlap so heavily that escaping becomes unclear.

The total marked area must leave meaningful safe space.

### Hit feedback

> HIT BY BOMB BELLY

---

# 12. Interface and Feedback

The interface must be mobile-first.

Important interactions should work through large touch targets without hover.

## Vote Screen

Show exactly two large Mutation cards.

Each card shows:

- Name
- Silhouette
- Action verb
- Danger
- Counterplay
- Player avatar tokens
- Vote countdown

The selected card should respond clearly when tapped.

When a player changes their vote, their avatar token should visibly move to the new card.

## Survival HUD

Show only:

- Survival timer
- Three Integrity icons
- Installed Mutation icons
- Number of active and Captured players
- Short cause-of-hit text
- Off-screen monster or attack indicator

When only one active player remains, show:

> ONE SURVIVOR LEFT

## Attack Telegraph Language

Use a combination of:

- Shape
- Direction
- Animation
- Motion
- Icon
- Sound where appropriate
- Color

Color must never be the only signal.

Suggested shape language:

- Laser Eye: wedge and moving beam
- Rocket Legs: rectangular lane and arrows
- Bomb Belly: circular marker and fuse

## Camera

Use a readable third-person gameplay camera.

Players should retain normal camera control during survival.

Short scripted camera moments are acceptable for:

- Mutation attachment
- Round transition
- Final Result

Do not remove player control during an attack telegraph.

---

# 13. Visual and Tone Direction

The prototype should feel:

- Spooky
- Goofy
- Energetic
- Colorful
- Slightly dangerous
- Easy to read

Avoid:

- Gore
- Heavy body horror
- Realistic violence
- Dark environments that hide telegraphs
- Excessive particles
- Screen-filling flashes
- Serious cinematic horror

Greybox geometry is acceptable.

Prioritize:

1. Monster silhouette
2. Mutation readability
3. Telegraph clarity
4. Contributor attribution
5. Result framing

Do not spend significant time on environmental decoration before the complete loop works.

---

# 14. Explicitly Out of Scope

Do not build:

- Rafts
- Ember
- Fuel
- Modules
- Gathering
- Day/night cycles
- Minions
- Base defense
- Player weapons
- Boss health
- Boss damage phases
- General chase AI
- Complex pathfinding
- A third Mutation round
- More than three playable Mutations
- Vacuum Mouth
- Frog Legs
- Slime Back
- Signature combos
- Crafting
- Inventory
- Currency
- Rewards economy
- Saving
- Data progression
- Blueprint systems
- Monsterpedia
- Quests
- Daily systems
- Weekly systems
- Shops
- Monetization
- Cosmetics
- Multiple arenas
- Matchmaking systems
- Private servers
- Trading
- Pets
- Roles
- Rebirth
- Production-quality art

Do not expand scope merely because implementation is progressing well.

A clean two-round prototype is more valuable than a larger unfinished game.

---

# 15. Required Final Experience

The completed prototype must deliver this experience from beginning to end:

> Spawn in the lab  
> Choose a Mutation  
> See who chose it  
> Watch the part attach  
> Survive its attack  
> Restore the group  
> Choose another Mutation  
> Watch the monster keep both parts  
> Survive both accumulated attacks  
> See the final monster  
> Press Play Again

The prototype should make players naturally say something similar to:

> You gave it Rocket Legs and got us all captured.

The most important playable chain is:

> VOTE → ATTACH → ATTACK → SURVIVE → ONE MORE MUTATION

Protect that chain above everything else.

---

# 16. Your Implementation Freedom

You decide:

- How the Roblox project is structured
- Which systems or patterns are used
- How the world is generated
- How multiplayer state is managed
- How attacks and telegraphs are implemented
- How UI is organized
- How temporary assets are created
- How the game resets between runs

Use the simplest reliable solution that produces the intended player experience.

Do not ask for architecture approval unless a genuinely blocking repository limitation exists.

When a detail is unspecified, choose the option that best supports:

- Fast first consequence
- Mobile readability
- Fair survival
- Clear social causality
- Clean replay
- Small prototype scope

---

# 17. Final Delivery

Build the complete playable prototype in the repository.

At the end, provide a concise summary containing:

- What was created
- How to open and play it
- Any game-design assumptions you made
- Any requested feature that could not be completed
- Any deliberate deviation from this brief

Do not finish with only recommendations or a future implementation plan.

Make the playable game now.