--!strict
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SoundList = require(ReplicatedStorage.Source.SharedConstants.Sounds)

type SoundEntry = SoundList.SoundEntry

local SOUNDS_FOLDER_NAME = "Sounds"
local BACKGROUND_GROUP_NAME = "BackgroundGroup"
local SFX_GROUP_NAME = "SFXGroup"
local MAIN_SOUND_NAME = "MainSound"
local SFX_TEMPLATE_NAME = "SFX1"
local LOCAL_SOUND_TEMPLATE_NAME = "LocalSound"

-- Fallback lifetime for one-shot clones whose Ended never fires (e.g. a bad
-- or unloaded asset id). Any one-shot SFX longer than this gets cut off —
-- raise it if the game ships longer one-shot sounds.
local ONE_SHOT_LIFETIME_SECONDS = 10

-- Lower bound for randomized PlaybackSpeed. A PitchVariation >= 1 could
-- otherwise roll a PlaybackSpeed of 0 (or negative), which stalls playback
-- forever — Ended never fires and the clone sits until the Debris window
-- expires. Clamping keeps every roll audible and finite.
local MIN_PLAYBACK_SPEED = 0.05

local rng = Random.new()

local SoundController = {}

local SoundsFolder = workspace:WaitForChild(SOUNDS_FOLDER_NAME)

local function setProps(instance: Instance, props: { [string]: any })
	local target = instance :: any
	for propName, value in props do
		target[propName] = value
	end
end

local function getSoundEntry(name: string): SoundEntry
	local entry = SoundList[name]
	if not entry then
		error(`Sound "{name}" is not defined in SharedConstants/Sounds.`)
	end
	return entry
end

local function applySoundEntry(sound: Sound, entry: SoundEntry)
	sound.SoundId = entry.SoundId
	sound.Volume = entry.Volume
	sound.Looped = entry.Looped == true
end

-- Clones the template, applies the entry plus a random pitch roll, plays it,
-- and lets the clone destroy itself. Overlapping calls never cut each other off.
local function playOneShot(name: string, template: Sound, parent: Instance)
	local entry = getSoundEntry(name)
	if entry.Looped then
		warn(`Sound "{name}" is Looped — one-shot playback would never end. Use PlayMainSound for looped audio.`)
		return
	end

	local sound = template:Clone()
	sound.Name = name .. "_OneShot"
	applySoundEntry(sound, entry)

	local pitchVariation = entry.PitchVariation
	if pitchVariation ~= nil and pitchVariation > 0 then
		sound.PlaybackSpeed = math.max(MIN_PLAYBACK_SPEED, 1 + rng:NextNumber(-pitchVariation, pitchVariation))
	end

	-- Not tracked in a Connections container: Once disconnects itself after
	-- firing and the sound is destroyed immediately after, so there is
	-- nothing left to leak. The Debris:AddItem below covers the case where
	-- Ended never fires at all.
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	Debris:AddItem(sound, ONE_SHOT_LIFETIME_SECONDS)

	sound.Parent = parent
	sound:Play()
end

--- Plays a one-shot 2D sound effect through the SFX group. Safe to call
--- rapidly: each call gets its own Sound instance and pitch roll. Does not
--- wait for playback to finish; may yield briefly until SetUp() has created
--- the sound groups.
function SoundController:PlaySFX1(name: string)
	local sfxGroup = SoundsFolder:WaitForChild(SFX_GROUP_NAME)
	local template = sfxGroup:WaitForChild(SFX_TEMPLATE_NAME) :: Sound
	playOneShot(name, template, sfxGroup)
end

--- Plays a one-shot positional sound parented to `parent` (3D falloff from
--- the LocalSound template). Does not wait for playback to finish; may yield
--- briefly until SetUp() has created the sound groups. The clone cleans
--- itself up.
function SoundController:PlayLocalSound(name: string, parent: Instance)
	local sfxGroup = SoundsFolder:WaitForChild(SFX_GROUP_NAME)
	local template = sfxGroup:WaitForChild(LOCAL_SOUND_TEMPLATE_NAME) :: Sound
	playOneShot(name, template, parent)
end

--- Plays (or restarts) the shared background music/sound.
function SoundController:PlayMainSound(name: string)
	local entry = getSoundEntry(name)
	local backgroundGroup = SoundsFolder:WaitForChild(BACKGROUND_GROUP_NAME)
	local mainSound = backgroundGroup:WaitForChild(MAIN_SOUND_NAME) :: Sound
	applySoundEntry(mainSound, entry)
	mainSound.TimePosition = 0
	mainSound:Play()
end

--- Creates (or reuses) a named, non-local sound inside an existing SoundGroup
--- and plays it from the start.
function SoundController:CustomSound(soundName: string, customName: string, soundGroupName: string)
	local entry = SoundList[soundName]
	if not entry then
		return
	end

	local soundGroup = SoundsFolder:FindFirstChild(soundGroupName)
	if not soundGroup or not soundGroup:IsA("SoundGroup") then
		warn(`SoundGroup "{soundGroupName}" not found.`)
		return
	end

	local existing = soundGroup:FindFirstChild(customName)
	local sound: Sound
	if existing and existing:IsA("Sound") then
		sound = existing
	else
		sound = Instance.new("Sound")
		sound.Name = customName
		sound.SoundGroup = soundGroup
		sound.Parent = soundGroup
	end

	applySoundEntry(sound, entry)
	sound.TimePosition = 0
	sound:Play()
end

--- Creates a custom SoundGroup under the Sounds folder with the given properties.
function SoundController:CustomSoundGroup(properties: { [string]: any })
	local newGroup = Instance.new("SoundGroup")
	setProps(newGroup, properties)
	newGroup.Parent = SoundsFolder
end

--- Removes a created (or predetermined) sound or group by name.
function SoundController:RemoveCustom(name: string, parentName: string)
	if parentName == SOUNDS_FOLDER_NAME then
		SoundsFolder:WaitForChild(name):Destroy()
	else
		SoundsFolder:WaitForChild(parentName):WaitForChild(name):Destroy()
	end
end

--- Creates the SoundGroups and template Sounds. Call once from the server entry point.
function SoundController:SetUp()
	local backgroundGroup = Instance.new("SoundGroup")
	backgroundGroup.Name = BACKGROUND_GROUP_NAME
	backgroundGroup.Volume = 0.4
	backgroundGroup.Parent = SoundsFolder

	local sfxGroup = Instance.new("SoundGroup")
	sfxGroup.Name = SFX_GROUP_NAME
	sfxGroup.Volume = 0.2
	sfxGroup.Parent = SoundsFolder

	local mainSound = Instance.new("Sound")
	mainSound.Name = MAIN_SOUND_NAME
	mainSound.SoundGroup = backgroundGroup
	mainSound.Volume = 0.3
	mainSound.Parent = backgroundGroup

	local sfxTemplate = Instance.new("Sound")
	sfxTemplate.Name = SFX_TEMPLATE_NAME
	sfxTemplate.SoundGroup = sfxGroup
	sfxTemplate.Parent = sfxGroup

	local localSoundTemplate = Instance.new("Sound")
	localSoundTemplate.Name = LOCAL_SOUND_TEMPLATE_NAME
	localSoundTemplate.SoundGroup = sfxGroup
	localSoundTemplate.RollOffMaxDistance = 30
	localSoundTemplate.Parent = sfxGroup
end

return SoundController
