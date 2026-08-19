--!strict

--[[
	Player-facing strings for BUILD A MONSTER... THEN RUN!
	Centralized (like SharedConstants/PlayerFacingString) so tone stays
	consistent and translation stays possible. Formats use string.format.
--]]

local GameString = {
	ChooseWhatWillChaseYou = "CHOOSE WHAT WILL CHASE YOU",
	VoteSubtext = "TAP A PART. YOU CAN CHANGE YOUR VOTE UNTIL IT LOCKS.",
	TieRule = "TIE OR NO VOTES: THE LAB PICKS THE LOWER DANGER PART",

	-- Contributor callouts
	MadeItWorseFormat = "%s MADE IT WORSE: %s", -- "LINH MADE IT WORSE: LASER EYE"
	MadeItWorsePlusFormat = "%s +%d MADE IT WORSE: %s", -- "LINH +2 MADE IT WORSE: LASER EYE"
	TheLabMadeItWorse = "THE LAB", -- fallback contributor when nobody voted

	-- Survival + debrief
	SurviveFormat = "SURVIVE: %s",
	YouSurvivedYourIdea = "YOU SURVIVED YOUR IDEA",
	LastSurvivorFormat = "%s WAS THE LAST ONE STANDING",
	OneSurvivorLeft = "ONE SURVIVOR LEFT",

	-- Sprint
	Sprint = "SPRINT",

	-- Flashlight
	Flashlight = "LIGHT",
	FlashlightOnHint = "[F] LIGHT ON",
	FlashlightOffHint = "[F] LIGHT OFF",

	-- Hit + capture feedback
	HitByFormat = "HIT BY %s",
	FellOutOfTheLab = "YOU FELL OUT OF THE LAB",
	CapturedByFormat = "CAPTURED BY %s",
	CapturedByTheLab = "CAPTURED",
	SurviveTheRoundToReturn = "SURVIVE THE ROUND TO RETURN",
	NextSurvivor = "NEXT SURVIVOR",
	SpectatingFormat = "WATCHING %s",

	-- Chamber
	FindTheRelays = "POWER EVERY RELAY TO OPEN THE EXIT",
	RelayProgressFormat = "RELAYS %d/%d",
	ExitUnlocked = "EXIT UNLOCKED — GET OUT!",
	ChamberEnterFormat = "CHAMBER %d/%d",
	ChamberClearedFormat = "CHAMBER %d/%d CLEARED",
	AllChambersCleared = "ALL CHAMBERS CLEARED",
	MonsterWakesFormat = "THE MONSTER WAKES IN %d",
	MonsterAwake = "RUN.",
	TheMonster = "THE MONSTER",
	ChamberDoorPromptAction = "OPEN",
	ChamberDoorPromptObject = "DOOR",
	ChamberDoorJammedPromptAction = "FORCE",
	ChamberDoorJammedPromptObject = "JAMMED DOOR",
	-- The relay prompt states the cost up front: holding it calls the monster.
	ChamberRelayPromptAction = "GRAB TO POWER",
	ChamberRelayPromptObject = "RELAY — IT WILL HEAR YOU",
	-- Lockers. The prompt never promises safety, because the locker cannot
	-- know whether it was seen (design/gdd/chamber-lockers.md §3.3).
	ChamberLockerPromptAction = "HIDE",
	ChamberLockerPromptObject = "LOCKER",
	ChamberLockerOccupiedPromptObject = "LOCKER — OCCUPIED",
	LockerHidingHintKeyboard = "E TO GET OUT",
	LockerHidingHintGamepad = "B TO GET OUT",
	LockerHidingHintTouch = "TAP TO GET OUT",
	LockerFound = "IT KNOWS",
	LockerBailHint = "GET OUT NOW",
	RelayCalling = "CALLING IT HERE",
	RelayCallHeard = "IT HEARD YOU",
	RelayCallLost = "YOU RANG IT FOR NOTHING",
	-- The stabilise dial (UISurvivalHud). The needle's own colour carries "you
	-- are slipping" and the key caps on the bar carry the axis, so the hint
	-- line below it only ever has to say how to let go.
	RelayStabiliseCapLeftKeyboard = "A ◀",
	RelayStabiliseCapRightKeyboard = "▶ D",
	RelayStabiliseCapLeftGamepad = "◀",
	RelayStabiliseCapRightGamepad = "▶",
	RelayStabiliseHintKeyboard = "HOLD IT STEADY — E TO LET GO",
	RelayStabiliseHintGamepad = "LEFT STICK — B TO LET GO",
	RelayStabiliseHintTouch = "HOLD THE ARROWS TO STEADY IT",

	-- Lobby
	LobbyReadyFormat = "READY %d/%d",
	LobbyStartingFormat = "STARTING IN %d",
	LobbyRunInProgress = "EXPERIMENT IN PROGRESS",
	LobbyPromptAction = "READY UP",
	LobbyPromptObject = "MASTER SWITCH",

	-- Result screen
	MonsterWon = "THE MONSTER YOU BUILT WON",
	BackToTheLobby = "BACK TO THE LOBBY",
	TotalDangerFormat = "TOTAL DANGER: %s",
	RunDurationFormat = "RUN TIME: %d:%02d",
	ContributedByFormat = "by %s",

	-- Mutation callouts
	RelayDrainedBanner = "IT UNDID A RELAY",
	RelayDrainedSubtitleFormat = "RELAYS %d/%d — GO BACK", -- pressed, total
	IronLungScreamBanner = "IT SCREAMED",
	IronLungScreamSubtitle = "YOUR BREATH IS GONE AND THE DOORS ARE SHUT",

	-- Mutation cards
	PassiveVerb = "ALWAYS ON", -- shown where an attack mutation names its action

	-- HUD
	ActiveCapturedFormat = "%d ACTIVE · %d JARRED",
	DangerStar = "★",
	DangerStarEmpty = "☆",
}

return GameString
