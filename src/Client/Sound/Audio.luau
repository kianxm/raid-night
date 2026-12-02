--!strict
--[[
	Audio (owner: ui agent): named sound cues. Every cue has an approved Creator Store or CC0
	sound (assets/LEDGER.md, F21 rows). To change a sound, paste its "rbxassetid://..." into
	CUES below; no other code changes. An id of "" keeps a cue silent. Volumes follow the
	player's settings. Client-only: Cue is not a shared contract.
]]

local SoundService = game:GetService("SoundService")

local SettingsState = require(script.Parent.Parent:WaitForChild("Hud"):WaitForChild("SettingsState"))

local Audio = {}

export type Cue = {
	id: string, -- "" = not made yet: the cue is silent
	kind: "music" | "sfx",
	volume: number, -- base volume 0..1, scaled by the matching setting
	looped: boolean,
	maxSeconds: number?, -- one-shots only: stop and destroy after this long (a long clip, cut short)
}

Audio.CUES = {
	alarmSting = { id = "rbxassetid://1843033986", kind = "sfx", volume = 1, looped = false, maxSeconds = 3 }, -- den breach alarm; LEDGER: approved
	escapeJingle = { id = "rbxassetid://9045129322", kind = "sfx", volume = 0.9, looped = false }, -- raid escape; LEDGER: approved
	uiClick = { id = "rbxassetid://9125933460", kind = "sfx", volume = 0.5, looped = false }, -- LEDGER: approved
	uiHover = { id = "rbxassetid://9125933460", kind = "sfx", volume = 0.15, looped = false }, -- same clip, very quiet
	critterIdle = { id = "rbxassetid://9112751731", kind = "sfx", volume = 0.4, looped = false }, -- under 1 second; LEDGER: approved
	musicLoop = { id = "rbxassetid://119326288147250", kind = "music", volume = 0.7, looped = true }, -- lo-fi night den loop; LEDGER: approved
} :: { [string]: Cue }

local music: Sound? = nil

local function volume(cue: Cue): number
	return SettingsState.volumeFor(cue.kind, cue.volume, SettingsState.get())
end

local function make(cue: Cue): Sound
	local s = Instance.new("Sound")
	s.SoundId = cue.id
	s.Looped = cue.looped
	s.Volume = volume(cue)
	s.Parent = SoundService
	return s
end

-- Plays a one-shot cue. Unknown names and empty ids do nothing.
function Audio.play(name: string)
	local cue = Audio.CUES[name]
	if not cue or cue.id == "" or cue.looped then
		return
	end
	local s = make(cue)
	s.Ended:Once(function()
		s:Destroy()
	end)
	s:Play()
	local limit = cue.maxSeconds
	if limit then
		task.delay(limit, function()
			if s.Parent then
				s:Stop()
				s:Destroy()
			end
		end)
	end
end

local eventMusic: Sound? = nil

-- Night event music (F23): while an event runs with a real track, the normal loop pauses and the
-- event track loops at `volumeScale` (the Config row's music.volume), both on the player's music
-- setting. `assetId` nil, 0 or not a whole positive number = nothing plays and the normal loop
-- resumes. Safe to call again with the same or a new id.
function Audio.setEventMusic(assetId: any, volumeScale: any)
	if eventMusic then
		eventMusic:Destroy()
		eventMusic = nil
	end
	local valid = type(assetId) == "number" and assetId > 0 and assetId == math.floor(assetId) and assetId < 2 ^ 53
	if not valid then
		if music then
			music:Resume()
		end
		return
	end
	local base = if type(volumeScale) == "number" and volumeScale == volumeScale
		then math.clamp(volumeScale, 0, 1)
		else 0.4
	local s = Instance.new("Sound")
	s.Name = "EventMusic"
	s.SoundId = "rbxassetid://" .. string.format("%d", assetId :: number)
	s.Looped = true
	s.Volume = SettingsState.volumeFor("music", base, SettingsState.get())
	s.Parent = SoundService
	eventMusic = s
	SettingsState.onChanged(function()
		if eventMusic == s then
			s.Volume = SettingsState.volumeFor("music", base, SettingsState.get())
		end
	end)
	if music then
		music:Pause()
	end
	s:Play()
end

-- Starts the music loop (once) and keeps its volume on the music slider.
function Audio.startMusic()
	local cue = Audio.CUES.musicLoop
	if music or cue.id == "" then
		return
	end
	local s = make(cue)
	music = s
	s:Play()
	if eventMusic then
		s:Pause() -- an event track is already playing
	end
	SettingsState.onChanged(function()
		s.Volume = volume(cue)
	end)
end

return Audio
