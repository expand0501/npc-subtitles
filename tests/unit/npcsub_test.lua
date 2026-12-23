-- Offline tests for npcsub: recording lookup and which NPCs get a subtitle (tools\lua-test.ps1 -Mod npc-subtitles).
local T = require("harness")

local V = {}
V.__index = V
function V:set(x, y, z)
	if type(x) == "table" then x, y, z = x.x, x.y, x.z end
	self.x, self.y, self.z = x, y, z
	return self
end
function V:sub(o) self.x, self.y, self.z = self.x - o.x, self.y - o.y, self.z - o.z return self end
function V:magnitude() return math.sqrt(self.x ^ 2 + self.y ^ 2 + self.z ^ 2) end
function V:normalize() return self end
function V:distance_to_sqr(o) return (self.x - o.x) ^ 2 + (self.y - o.y) ^ 2 + (self.z - o.z) ^ 2 end
local function vec(x, y, z) return setmetatable({ x = x or 0, y = y or 0, z = z or 0 }, V) end

local function window()
	return {
		Show = function(s, v) s.on = v end, SetText = function(s, t) s.str = t end, SetWndPos = function(s, p) s.px, s.py = p.x, p.y end,
		SetWndSize = function() end, SetFont = function() end, SetTextColor = function() end,
		AdjustHeightToText = function() end, GetHeight = function() return 20 end,
	}
end

local function world(existing, lengths, mcm)
	local w = { now = 1000, npcs = {}, blocked = {}, cb = {}, rays = 0, shown_hud = true }
	local ignored
	local stubs = {
		vector = vec, vector2 = vec, Frect = function() return { set = function(s) return s end } end,
		time_global = function() return w.now end, printf = function() end, ui_mcm = { get = function(p) return mcm and mcm[p] end },
		getFS = function() return { exist = function(_, _, p) return existing[p] end } end,
		sound_object = function(p) return { length = function() return lengths[p] or 0 end } end,
		IsStalker = function() return true end, IsMonster = function() return false end,
		clamp = function(v, a, b) return math.max(a, math.min(b, v)) end,
		main_hud_shown = function() return w.shown_hud end,
		GetARGB = function() return 0 end, CUIScriptWnd = {},
		GetFontLetterica16Russian = function() return 16 end, GetFontLetterica18Russian = function() return 18 end, GetFontLetterica25 = function() return 25 end,
		game = { world2ui = function(p) return { x = p.x < 0 and -9999 or 500, y = 300 } end, translate_string = function(s) return s == "npcsub_game_language" and "ru" or "T:" .. s end },
		level = { object_by_id = function(id) return w.npcs[id] end },
		device = function() return { cam_pos = vec(), width = 1920, height = 1080 } end,
		db = { actor = { position = function() return vec() end, alive = function() return true end } },
		ray_pick = function()
			w.rays = w.rays + 1
			local pick = {}
			for _, k in ipairs({ "set_position", "set_direction", "set_range", "set_flags" }) do pick[k] = function() end end
			function pick:set_ignore_object(o) ignored = o end
			function pick:query() return w.blocked[ignored] end
			function pick:get_result() return { material_vis_transparency_factor = 0 } end
			return pick
		end,
		CScriptXmlInit = function() return { ParseFile = function() end, InitTextWnd = window } end,
		get_hud = function() return { AddDialogToRender = function(_, h) w.hud = h end, RemoveDialogToRender = function() w.hud = nil end } end,
		RegisterScriptCallback = function(n, f) w.cb[n] = f end,
		npcsub_lines = { lines = {
			["v\\fight\\a_"] = { ["1"] = { { len = 3000, id = "f", at = { 0 } } } },
			["v\\help\\a_"] = { ["1"] = { { len = 3000, id = "h", at = { 0 } } } },
			["v\\joke_"] = {
				["1"] = { { len = 5000, id = "a1", at = { 0, 2000 } }, { len = 7000, id = "b1", at = { 0 } } },
				["3"] = { { len = 4000, id = "a3", at = { 0 } } },
			},
		} },
	}
	-- luabind's class "name" (base): a table that builds instances
	stubs.class = function(name)
		return function()
			local cls = { SetWndRect = function() end }
			cls.__index = cls
			rawset(_G, name, setmetatable(cls, { __call = function() local o = setmetatable({}, cls) o:__init() return o end }))
		end
	end
	stubs.super = function() end
	w.lines = stubs.npcsub_lines.lines
	w.mod = T.load_script("npcsub", stubs)
	w.mod.on_game_start()
	w.cb.actor_on_first_update()
	function w.npc(id, x)
		local n = { x = x, sounds = 1, live = true }
		function n:id() return id end
		function n:name() return "npc" .. id end
		function n:alive() return self.live end
		function n:position() return vec(self.x) end
		function n:bone_position() return vec(self.x, 1.7) end
		function n:active_sound_count(only_playing) return only_playing and self.waiting and 0 or self.sounds end
		w.npcs[id] = n
		return n
	end
	function w.tick(ms)
		w.now = w.now + (ms or 0)
		w.hud:Update()
	end
	function w.texts()
		local r = {}
		for _, s in ipairs(w.hud.slots) do if s.visible then r[#r + 1] = s.text.str end end
		table.sort(r)
		return table.concat(r, " ")
	end
	return w
end

local FILES = { ["v\\joke_1.ogg"] = true, ["v\\joke_3.ogg"] = true }

T.test("a gap in the file numbers: position 2 is file 3", function()
	local w = world(FILES, { ["v\\joke_1"] = 5000, ["v\\joke_3"] = 4000 })
	T.eq(w.mod.find_recording("V\\joke_2").id, "a3")
end)

T.test("the length picks the recording; an unknown one has no text", function()
	T.eq(world(FILES, { ["v\\joke_1"] = 7010 }).mod.find_recording("v\\joke_1").id, "b1")
	T.eq(world(FILES, { ["v\\joke_1"] = 6000 }).mod.find_recording("v\\joke_1"), false)
	T.eq(world(FILES, {}).mod.find_recording("other\\hello_1"), false)
end)

local LEN = { ["v\\joke_1"] = 5000, ["v\\joke_3"] = 4000 }

T.test("lines follow the recording and end with it", function()
	local w = world(FILES, LEN)
	w.cb.on_phrase_callback("v\\joke_1", w.npc(1, 5))
	w.tick() T.eq(w.texts(), "T:a1_1_ru")
	w.tick(2100) T.eq(w.texts(), "T:a1_2_ru")
	w.tick(3000) T.eq(w.texts(), "")
end)

T.test("silence, a new line or death ends the text", function()
	local w = world(FILES, LEN)
	local n = w.npc(1, 5)
	w.cb.on_phrase_callback("v\\joke_1", n) w.tick() w.tick(600) T.eq(w.texts(), "T:a1_1_ru")
	n.sounds = 0 w.tick(300) T.eq(w.texts(), "")
	n.sounds = 1 w.cb.on_phrase_callback("v\\joke_1", n) w.tick()
	w.cb.on_phrase_callback("v\\shout_1", n) w.tick() T.eq(w.texts(), "")
	w.cb.on_phrase_callback("v\\joke_1", n) w.tick() n.live = false w.tick(300) T.eq(w.texts(), "")
end)

-- 0.1.1: a line already on screen is not cut off by a wall or the distance; only the next one needs a visible NPC
T.test("a shown line survives a wall and distance; the next one waits until the NPC is visible and near", function()
	for _, hide in ipairs({ "wall", "far" }) do
		local w = world(FILES, LEN)
		local n = w.npc(1, 5)
		w.cb.on_phrase_callback("v\\joke_1", n) w.tick()
		if hide == "wall" then w.blocked[n] = true else n.x = 16 end
		w.tick(1000) T.eq(w.texts(), "T:a1_1_ru")
		w.tick(900) T.eq(w.texts(), "T:a1_1_ru")
		w.tick(200) T.eq(w.texts(), "T:a1_1_ru") -- line 2 began between checks: no blink, decided on the next frame
		w.tick(10) T.eq(w.texts(), "")
		w.tick(300) T.eq(w.texts(), "")
		w.blocked[n] = nil n.x = 5
		w.tick(300) T.eq(w.texts(), "T:a1_2_ru")
	end
end)

T.test("no line starts out of range or behind a wall; off screen text is not drawn and comes back", function()
	local w = world(FILES, LEN)
	local n = w.npc(1, 16)
	w.cb.on_phrase_callback("v\\joke_1", n) w.tick() T.eq(w.texts(), "")
	n.x = 5 w.blocked[n] = true w.tick(300) T.eq(w.texts(), "")
	w.blocked[n] = nil w.tick(300) T.eq(w.texts(), "T:a1_1_ru")
	n.x = -5 w.tick(10) T.eq(w.texts(), "")
	n.x = 5 w.tick(10) T.eq(w.texts(), "T:a1_1_ru")
end)

T.test("the nearest three get a text, and no ray is spent on the rest", function()
	local w = world(FILES, LEN)
	for i = 1, 5 do w.cb.on_phrase_callback(i == 5 and "v\\joke_2" or "v\\joke_1", w.npc(i, 10 - i)) end
	w.tick()
	T.eq(w.texts(), "T:a1_1_ru T:a1_1_ru T:a3_1_ru")
	T.eq(w.rays, 3)
end)

T.test("no work and no text with the HUD hidden; nothing left after a level change", function()
	local w = world(FILES, LEN)
	w.cb.on_phrase_callback("v\\joke_1", w.npc(1, 5))
	w.shown_hud = false w.tick() T.eq(w.texts(), "") T.eq(w.rays, 0)
	w.cb.actor_on_net_destroy()
	T.eq(w.hud, nil)
	w.cb.on_phrase_callback("v\\joke_1", w.npcs[1])
end)

T.test("combat lines off: no text for fight, everything else stays", function()
	local files = { ["v\\fight\\a_1.ogg"] = true, ["v\\help\\a_1.ogg"] = true }
	local len = { ["v\\fight\\a_1"] = 3000, ["v\\help\\a_1"] = 3000 }
	for _, on in ipairs({ true, false }) do
		local w = world(files, len, { ["npcsub/combat"] = on })
		w.cb.on_phrase_callback("v\\Fight\\a_1", w.npc(1, 5))
		w.cb.on_phrase_callback("v\\help\\a_1", w.npc(2, 6))
		w.tick()
		T.eq(w.texts(), on and "T:f_1_ru T:h_1_ru" or "T:h_1_ru")
	end
end)

T.test("a list of paths: the position counts over all of them, the voice folder comes from the first", function()
	local files = { ["v\\fight\\fire\\fire_1.ogg"] = true, ["v\\fight\\threat\\far_1.ogg"] = true, ["v\\fight\\threat\\far_2.ogg"] = true }
	local w = world(files, { ["v\\fight\\threat\\far_2"] = 900 })
	w.lines["v\\fight\\threat\\far_"] = { ["2"] = { { len = 900, id = "far2", at = { 0 } } } }
	T.eq(w.mod.find_recording("v\\fight\\fire\\fire_,fight\\threat\\far_3").id, "far2")
end)

T.test("a path ending in a digit: a whole file name, and a longer position first", function()
	local files = { ["v\\story_1.ogg"] = true }
	for i = 0, 11 do files["v\\talk_" .. i .. ".ogg"] = true end
	local w = world(files, { ["v\\story_1"] = 700, ["v\\talk_10"] = 800 })
	w.lines["v\\story_"] = { ["1"] = { { len = 700, id = "s", at = { 0 } } } }
	w.lines["v\\talk_"] = { ["10"] = { { len = 800, id = "t10", at = { 0 } } } }
	w.lines["v\\talk_1"] = { ["0"] = { { len = 800, id = "wrong", at = { 0 } } } }
	T.eq(w.mod.find_recording("v\\story_11").id, "s")
	T.eq(w.mod.find_recording("v\\talk_11").id, "t10")
end)

T.test("a queued line shows when the voice starts and keeps its timing", function()
	local w = world(FILES, LEN)
	local n = w.npc(1, 5)
	n.waiting = true
	w.cb.on_phrase_callback("v\\joke_1", n)
	w.tick() w.tick(3000) T.eq(w.texts(), "")
	w.shown_hud = false n.waiting = false w.tick(300)
	w.shown_hud = true w.tick(300) T.eq(w.texts(), "T:a1_1_ru")
	w.tick(1800) T.eq(w.texts(), "T:a1_2_ru")
end)

T.test("a queued line that never starts is dropped", function()
	local w = world(FILES, LEN)
	local n = w.npc(1, 5)
	n.waiting = true
	w.cb.on_phrase_callback("v\\joke_1", n)
	w.tick() w.tick(66000)
	n.waiting = false w.tick(300) T.eq(w.texts(), "")
end)

T.test("a nearer speaker doesn't take the place of a text on screen", function()
	local w = world(FILES, LEN, { ["npcsub/max"] = 1 })
	w.cb.on_phrase_callback("v\\joke_1", w.npc(1, 9)) w.tick()
	w.cb.on_phrase_callback("v\\joke_2", w.npc(2, 3)) w.tick(300)
	T.eq(w.texts(), "T:a1_1_ru")
	w.tick(1800) w.tick(10) T.eq(w.texts(), "T:a1_2_ru") -- nor at the recording's next part
end)

return T.run()
