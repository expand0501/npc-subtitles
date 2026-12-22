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

local function world(existing, lengths)
	local w = { now = 1000, npcs = {}, blocked = {}, cb = {}, rays = 0, shown_hud = true }
	local ignored
	local stubs = {
		vector = vec, vector2 = vec, Frect = function() return { set = function(s) return s end } end,
		time_global = function() return w.now end, printf = function() end, ui_mcm = { get = function() end },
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
		function n:active_sound_count() return self.sounds end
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

T.test("walls hide a text after the grace time, leaving the screen at once, distance never shows it", function()
	local w = world(FILES, LEN)
	local n = w.npc(1, 5)
	w.cb.on_phrase_callback("v\\joke_1", n) w.tick()
	w.blocked[n] = true
	w.tick(300) T.eq(w.texts(), "T:a1_1_ru")
	w.tick(400) T.eq(w.texts(), "")
	w.blocked[n] = nil w.tick(300) T.eq(w.texts(), "T:a1_1_ru")
	n.x = -5 w.tick(10) T.eq(w.texts(), "")
	n.x = 16 w.tick(1000) T.eq(w.texts(), "")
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

return T.run()
