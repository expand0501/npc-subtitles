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
		SetWndSize = function(s, p) s.w, s.h = p.x, p.y end, SetFont = function(s, f) s.font = f end, SetTextAlignment = function(s, a) s.align = a end,
		InitTexture = function(s, t) s.texture = t end, SetTextureColor = function(s, c) s.color = c end, SetTextColor = function(s, c) s.color = c end,
		SetColor = function(s, c) s.color = c end, AdjustWidthToText = function(s) s.w = 6 * #s.str end, GetWidth = function(s) return s.w end,
		-- wraps at words like the engine: 6 units per letter
		AdjustHeightToText = function(s)
			local lines, at = 1, 0
			for word in (s.str or ""):gmatch("%S+") do
				local w = 6 * #word
				if at > 0 and at + 6 + w > s.w then lines, at = lines + 1, w else at = at + (at > 0 and 6 or 0) + w end
			end
			s.h = 20 * lines
		end,
		GetHeight = function(s) return s.h end,
	}
end

-- What the tests play with unless they say otherwise (0.6.0 has other defaults); mcm.defaults = true: the mod's own.
local BASE = { ["npcsub/distance"] = 15, ["npcsub/offscreen"] = false, ["npcsub/names"] = false, ["npcsub/font"] = "medium" }

local function world(existing, lengths, mcm)
	local w = { now = 1000, npcs = {}, blocked = {}, cb = {}, rays = 0, shown_hud = true }
	local ignored = {}
	local stubs = {
		vector = vec, vector2 = vec, Frect = function() return { set = function(s) return s end } end,
		time_global = function() return w.now end, printf = function() end, ui_mcm = { get = function(p)
			if mcm and mcm[p] ~= nil then return mcm[p] end
			if not (mcm and mcm.defaults) then return BASE[p] end
		end },
		getFS = function() return { exist = function(_, _, p) return existing[p] end } end,
		sound_object = function(p) return { length = function() return lengths[p] or 0 end } end,
		IsStalker = function() return true end, IsMonster = function() return false end,
		clamp = function(v, a, b) return math.max(a, math.min(b, v)) end,
		main_hud_shown = function() return w.shown_hud end,
		get_console_cmd = function() return not w.hud_draw_off end, _HUD_STATE = true, Check_UI = function() return w.window end,
		actor_menu = { last_mode = 0 }, pda = { dialog_closed = true }, axr_main = {},
		mob_sound = { pick_sound_from_set = function() return w.pick end },
		mob_trader = { mob_trader = { reset_scheme = function(self) if not self.quiet then w.stubs.mob_sound.pick_sound_from_set("set") end end } },
		GetARGB = function(a, r, g, b) return { a = a, r = r, g = g, b = b } end, game_object = { enemy = 2 }, CGameFont = { alLeft = 0, alRight = 1, alCenter = 2 }, CUIScriptWnd = {},
		GetFontLetterica16Russian = function() return 16 end, GetFontLetterica18Russian = function() return 18 end, GetFontLetterica25 = function() return 25 end,
		game = { world2ui = function(p) return { x = p.x < 0 and -9999 or w.by_distance and p.x * 200 or 500, y = w.screen_y or 300 } end, translate_string = function(s) return s == "npcsub_game_language" and (mcm and mcm.game_lang or "ru") or w.long or "T:" .. s end },
		level = { object_by_id = function(id) return w.npcs[id] end },
		device = function() return { cam_pos = vec(), cam_dir = vec(1), cam_top = vec(0, 1), cam_right = vec(0, 0, -1), fov = 67, width = w.screen_w or 1920, height = w.screen_h or 1080 } end,
		db = { actor = { position = function() return vec() end, alive = function() return true end, get_attached_vehicle = function() return w.car end } },
		ray_pick = function()
			w.rays = w.rays + 1
			ignored = {}
			local pick = {}
			for _, k in ipairs({ "set_position", "set_direction", "set_range", "set_flags" }) do pick[k] = function() end end
			function pick:set_ignore_object(o) ignored[o] = true end
			function pick:query()
				if w.car and not ignored[w.car] then return true end
				for o in pairs(ignored) do if w.blocked[o] then return true end end
				return false
			end
			function pick:get_result() return { material_vis_transparency_factor = 0 } end
			return pick
		end,
		CScriptXmlInit = function() return { ParseFile = function() end, InitTextWnd = window, InitFrame = window, InitStatic = window } end,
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
	w.stubs = stubs
	w.mod = T.load_script("npcsub", stubs)
	w.mod.on_game_start()
	w.cb.actor_on_first_update()
	function w.npc(id, x)
		local n = { x = x, sounds = 1, live = true }
		function n:id() return id end
		function n:character_name() return "Name" .. id end
		function n:character_community() return self.faction or "stalker" end
		function n:relation() return self.enemy and 2 or 0 end
		function n:name() return "npc" .. id end
		function n:alive() return self.live end
		function n:position() return vec(self.x, 0, self.z) end
		function n:bone_position() return vec(self.x, self.y or 1.7, self.z) end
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
		for _, s in ipairs(w.hud.slots) do if s.visible and not s.leaving then r[#r + 1] = s.line.text.str end end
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

T.test("combat lines: everyone, no enemies, off; everything else stays", function()
	local files = { ["v\\fight\\a_1.ogg"] = true, ["v\\help\\a_1.ogg"] = true }
	local len = { ["v\\fight\\a_1"] = 3000, ["v\\help\\a_1"] = 3000 }
	for mode, want in pairs({ all = "T:f_1_ru T:f_1_ru T:h_1_ru", friends = "T:f_1_ru T:h_1_ru", off = "T:h_1_ru" }) do
		local w = world(files, len, { ["npcsub/combat_lines"] = mode })
		w.npc(3, 7).enemy = true
		w.cb.on_phrase_callback("v\\Fight\\a_1", w.npc(1, 5))
		w.cb.on_phrase_callback("v\\help\\a_1", w.npc(2, 6))
		w.cb.on_phrase_callback("v\\fight\\a_1", w.npcs[3])
		w.tick()
		T.eq(w.texts(), want)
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

-- 0.4.0
local FIGHT = { ["v\\fight\\a_1.ogg"] = true, ["v\\help\\a_1.ogg"] = true }
local FIGHT_LEN = { ["v\\fight\\a_1"] = 3000, ["v\\help\\a_1"] = 3000 }
local function slot(w, id)
	for _, s in ipairs(w.hud.slots) do if s.entry and s.entry.id == id then return s end end
end

T.test("combat lines have their own distance and color", function()
	local w = world(FIGHT, FIGHT_LEN, { ["npcsub/combat_distance"] = 30 })
	w.cb.on_phrase_callback("v\\fight\\a_1", w.npc(1, 25))
	w.cb.on_phrase_callback("v\\help\\a_1", w.npc(2, 25))
	w.cb.on_phrase_callback("v\\help\\a_1", w.npc(3, 5))
	w.tick() T.eq(w.texts(), "T:f_1_ru T:h_1_ru")
	T.eq(slot(w, 1).line.text.color.b, 95) T.eq(slot(w, 3).line.text.color.b, 215)
	w = world(FIGHT, FIGHT_LEN, { ["npcsub/combat_color"] = false })
	w.cb.on_phrase_callback("v\\fight\\a_1", w.npc(1, 5)) w.tick()
	T.eq(slot(w, 1).line.text.color.b, 215)
end)

T.test("a text fades in, and out after its end; then nothing is left to do", function()
	local w = world(FILES, LEN)
	local n = w.npc(1, 5)
	w.cb.on_phrase_callback("v\\joke_1", n)
	w.tick() T.eq(slot(w, 1).line.text.color.a, 0)
	w.tick(100) T.eq(slot(w, 1).line.text.color.a, 127)
	w.tick(100) T.eq(slot(w, 1).line.text.color.a, 255)
	w.tick(500) n.sounds = 0
	w.tick(300) T.eq(w.texts(), "") T.eq(slot(w, 1).visible, true)
	w.tick(100) T.eq(slot(w, 1).line.text.color.a, 127)
	w.tick(150) T.eq(slot(w, 1), nil)
	w.tick(300) T.eq(w.hud.shown, false)
	for _, s in ipairs(w.hud.slots) do T.eq(s.line.text.on, false) T.eq(s.shadow.on, false) end
end)

T.test("the next recording of the same NPC replaces a text that is fading out", function()
	local w = world(FILES, LEN)
	local n = w.npc(1, 5)
	w.cb.on_phrase_callback("v\\joke_1", n) w.tick() w.tick(300)
	w.cb.on_phrase_callback("v\\joke_2", n) w.tick()
	local count = 0
	for _, s in ipairs(w.hud.slots) do if s.visible then count = count + 1 end end
	T.eq(count, 1) T.eq(w.texts(), "T:a3_1_ru")
end)

local function no_overlap(w)
	for i, a in ipairs(w.hud.slots) do
		for j = 1, i - 1 do
			local b = w.hud.slots[j]
			if a.visible and b.visible then
				T.eq(a.top + a.box_height <= b.top or b.top + b.box_height <= a.top or a.edge ~= nil and (a.left + a.box_width <= b.left or b.left + b.box_width <= a.left), true)
			end
		end
	end
end

T.test("overlapping texts are stacked; the one already on screen doesn't move; at the top edge they go below", function()
	for _, y in ipairs({ 300, 10 }) do
		local w = world(FILES, LEN, { ["npcsub/max"] = 6, ["npcsub/names"] = true })
		w.screen_y = y
		w.cb.on_phrase_callback("v\\joke_1", w.npc(1, 9)) w.tick()
		local first = slot(w, 1).top
		for i = 2, 6 do w.cb.on_phrase_callback("v\\joke_2", w.npc(i, i)) w.tick(10) end
		w.tick(300)
		T.eq(slot(w, 1).top, first)
		no_overlap(w)
		T.eq(slot(w, 2).top < first, y == 300)
	end
end)

T.test("texts side by side are not stacked until they meet", function()
	local w = world(FILES, LEN)
	w.by_distance = true -- 200 units on the screen per meter
	w.cb.on_phrase_callback("v\\joke_1", w.npc(1, 2))
	w.cb.on_phrase_callback("v\\joke_2", w.npc(2, 4)) w.tick()
	T.eq(slot(w, 1).top, slot(w, 2).top)
	w.npcs[2].x = 2.1 w.tick(10)
	no_overlap(w)
end)

local function joke(mcm, faction)
	local w = world(FILES, LEN, mcm)
	w.npc(1, 5).faction = faction
	w.cb.on_phrase_callback("v\\joke_1", w.npcs[1]) w.tick() w.tick(200)
	return w, slot(w, 1)
end

T.test("names and their color; changed settings", function()
	local w, s = joke()
	T.eq(s.name.text.on, false) T.eq(s.name.copies[1].on, false)
	w, s = joke({ ["npcsub/names"] = true }, "dolg")
	T.eq(s.name.text.str, "Name1") T.eq(s.name.text.on, true) T.eq(s.name.text.color.r, 230)
	T.eq(s.line.text.py - s.name.text.py, 20)
	w.cb.on_option_change() T.eq(w.texts(), "")
	w.tick(10) T.eq(w.texts(), "T:a1_1_ru")
	w, s = joke({ ["npcsub/names"] = true, ["npcsub/name_color"] = false }, "dolg")
	T.eq(s.name.text.color.r, 200)
end)

T.test("outline: four dark copies, off: one", function()
	local _, s = joke()
	for i = 1, 4 do T.eq(s.line.copies[i].on, true) T.eq(s.line.copies[i].str, s.line.text.str) end
	T.eq(s.line.copies[2].px < s.line.text.px, true)
	_, s = joke({ ["npcsub/outline"] = false })
	T.eq(s.line.copies[1].on, true) T.eq(s.line.copies[2].on, false)
end)

T.test("soft shadow: off, light, dark; reaches past the text on every side", function()
	for mode, alpha in pairs({ light = 89, dark = 127 }) do
		local _, s = joke({ ["npcsub/shadow"] = mode, ["npcsub/names"] = true })
		T.eq(s.shadow.on, true) T.eq(s.shadow.color.a, alpha)
		T.eq(s.shadow.px < s.left and s.shadow.py < s.top, true)
		T.eq(s.shadow.px + s.shadow.w > s.left + s.box_width and s.shadow.py + s.shadow.h > s.top + s.box_height, true)
	end
	local _, s = joke({ ["npcsub/shadow"] = "off" })
	T.eq(s.shadow.on, false)
end)

T.test("a long text: as few lines as possible, evenly filled, the box fits", function()
	local w = world(FILES, LEN)
	w.long = "one two three four five six seven eight ten" -- 258 units, 225 fit
	w.cb.on_phrase_callback("v\\joke_1", w.npc(1, 5)) w.tick()
	local s = slot(w, 1)
	T.eq(s.line.height, 40)
	T.eq(s.line.width < 160 and s.line.width >= 129, true)
	T.eq(s.box_width, s.line.width + 4)
	T.eq(s.line.copies[4].w, s.line.width)
	T.eq(math.abs(s.line.text.px + s.line.width / 2 - 500) < 0.01, true)
end)

-- places the later of two texts takes while its NPC sways around the given middle (0.01 m = 2 units sideways)
local function sway(middle_x, middle_y, by_x, by_y)
	local w = world(FILES, LEN)
	w.by_distance = true
	w.cb.on_phrase_callback("v\\joke_1", w.npc(1, 2)) w.cb.on_phrase_callback("v\\joke_2", w.npc(2, 2.4)) w.tick() w.tick(200)
	local plain = w.stubs.game.world2ui
	w.stubs.game.world2ui = function(p)
		local ui = plain(p)
		if p.x ~= 2 then ui.y = ui.y + (w.dy or 0) end
		return ui
	end
	local a, b = slot(w, 1), slot(w, 2)
	local jumps, last = 0, nil
	local function step(x, dy)
		w.npcs[2].x, w.dy = 2 + x / 200, dy
		w.tick(16)
		if last and math.abs(b.top - last) > 10 then jumps = jumps + 1 end
		last = b.top
	end
	local touch_x, touch_y = (a.box_width + b.box_width) / 2, a.box_height
	for i = 1, 60 do
		local s = math.sin(i * math.pi / 5 + 0.1)
		step(middle_x * touch_x + by_x * s, middle_y * touch_y + by_y * s)
	end
	local swaying = jumps
	step(touch_x + 40, 0)
	return swaying, a.top == b.top
end

T.test("two texts that only just touch: the later one doesn't jump back and forth, and returns when there is room", function()
	for _, c in ipairs({ { 1, 0, 2, 0 }, { 0.5, 1, 0, 2 }, { 0.5, -1, 0, 2 } }) do
		local jumps, back = sway(c[1], c[2], c[3], c[4])
		T.eq(jumps <= 1, true) T.eq(back, true)
	end
end)

T.test("a resolution change measures again and lays the text out anew", function()
	local w, s = joke()
	local width, pixel = w.hud.width, w.hud.pixel_x
	w.screen_w, w.screen_h = 3840, 1600
	w.cb.on_screen_resolution_changed()
	T.eq(w.hud.width < width, true) T.eq(w.hud.pixel_x, pixel / 2) T.eq(w.hud.pixel_y, 768 / 1600)
	w.tick(10) T.eq(w.texts(), "T:a1_1_ru")
	s = slot(w, 1)
	T.eq(math.abs(s.left - s.shadow.px - 10 * 1024 / 3840) < 0.01, true)
end)

T.test("all six places taken: a new speaker isn't overwritten by an NPC's next recording", function()
	local w = world(FILES, LEN, { ["npcsub/max"] = 6 })
	for i = 1, 6 do w.cb.on_phrase_callback("v\\joke_1", w.npc(i, i + 2)) end
	w.tick() w.tick(300)
	w.npcs[2].live = false
	w.cb.on_phrase_callback("v\\joke_2", w.npcs[1])
	w.cb.on_phrase_callback("v\\joke_2", w.npc(7, 1))
	w.tick(10)
	T.eq(slot(w, 7) ~= nil and not slot(w, 7).leaving, true)
	T.eq(slot(w, 1) ~= nil and not slot(w, 1).leaving, true)
	T.eq(slot(w, 2), nil)
end)

-- 0.5.0
T.test("each kind of line has its switch; story characters count as greetings", function()
	local names = { campfire = "talk\\jokes\\a_", idle = "states\\idle\\a_", meet = "states\\meet\\a_", wounded = "help\\wounded\\a_" }
	local also = { campfire = "reactions\\joke\\a_", idle = "states\\loot\\a_", meet = "talk\\use\\a_", wounded = "help\\combat\\a_" }
	local function says(kind, off, folder)
		local name = "characters_voice\\" .. folder
		local w = world({ [name .. "1.ogg"] = true }, { [name .. "1"] = 3000 }, off and { ["npcsub/" .. off] = false })
		w.lines[name] = { ["1"] = { { len = 3000, id = kind, at = { 0 } } } }
		w.cb.on_phrase_callback(name .. "1", w.npc(1, 5)) w.tick()
		return w.texts() ~= ""
	end
	for _, list in ipairs({ names, also }) do
		for kind, folder in pairs(list) do
			folder = "human\\stalker_1\\" .. folder
			T.eq(says(kind, nil, folder), true)
			for off in pairs(names) do T.eq(says(kind, off, folder), off ~= kind) end
		end
	end
	T.eq(says("meet", "meet", "scenario\\bar\\barman\\bar_barman_hello_"), false)
	T.eq(says("meet", "idle", "scenario\\bar\\barman\\bar_barman_hello_"), true)
	T.eq(says("campfire", "campfire", "human\\story\\reactions\\continue_"), false)
end)

local function away(mcm, x, z, y)
	local set = { ["npcsub/offscreen"] = true }
	for k, v in pairs(mcm or {}) do set[k] = v end
	local w = world(FILES, LEN, set)
	local n = w.npc(1, x)
	n.z, n.y = z, y
	w.cb.on_phrase_callback("v\\joke_1", n) w.tick() w.tick(200)
	return w, slot(w, 1), n
end

T.test("a speaker out of view: at the edge on their side, with name and arrow; off by default", function()
	local w = away({ ["npcsub/offscreen"] = false }, -3, 0)
	T.eq(w.texts(), "")
	for edge, at in pairs({ left = { -1, 6 }, right = { -1, -6 }, down = { -6, 1 }, up = { -0.0001, 0, 6 } }) do
		local w, s = away(nil, at[1], at[2], at[3])
		if edge == "up" then w.npcs[1].x = 0.5 w.stubs.game.world2ui = function() return { x = -9999, y = 0 } end w.tick(10) end
		T.eq(w.texts(), "T:a1_1_ru")
		T.eq(s.edge, edge) T.eq(s.arrow.on, true) T.eq(s.arrow.texture, "npcsub_arrow_" .. edge)
		T.eq(s.name.text.on, true) T.eq(s.name.text.str, "Name1") T.eq(s.arrow.color.r, 235)
		T.eq(s.left >= 0 and s.top >= 0 and s.left + s.box_width <= 1024 and s.top + s.box_height <= 768, true)
		T.eq(s.arrow.px >= s.left - 0.01 and s.arrow.px + s.arrow.w <= s.left + s.box_width + 0.01, true)
		T.eq(s.arrow.py >= s.top - 0.01 and s.arrow.py + s.arrow.h <= s.top + s.box_height + 0.01, true)
		if edge == "left" then T.eq(s.left < 20, true) T.eq(s.line.text.align, 0) T.eq(s.line.text.px >= s.arrow.px + s.arrow.w, true) end
		if edge == "right" then T.eq(s.left + s.box_width > 1000, true) T.eq(s.line.text.align, 1) T.eq(s.line.text.px + s.line.width <= s.arrow.px, true) end
		if edge == "up" then T.eq(s.name.text.py >= s.arrow.py + s.arrow.h, true) end
		if edge == "down" then T.eq(s.line.text.py + s.line.height <= s.arrow.py + 0.01, true) end
	end
end)

T.test("a speaker behind a wall gets no text out of view either", function()
	local w = world(FILES, LEN, { ["npcsub/offscreen"] = true })
	w.blocked[w.npc(1, -5)] = true
	w.cb.on_phrase_callback("v\\joke_1", w.npcs[1]) w.tick() w.tick(300)
	T.eq(w.texts(), "")
end)

T.test("turning towards and away: the text goes to the head and back, without the name and arrow, no hopping at the border", function()
	local w, s, n = away(nil, -3, 5)
	local x = 500
	w.stubs.game.world2ui = function() return { x = x, y = 300 } end
	x = 10 w.tick(10) T.eq(s.edge ~= nil, true) -- only just inside the screen
	x = 500 w.tick(10) T.eq(s.edge, nil) T.eq(s.arrow.on, false) T.eq(s.name.text.on, false) T.eq(s.line.text.align, 2)
	T.eq(math.abs(s.left + s.box_width / 2 - 500) < 0.01, true) T.eq(w.texts(), "T:a1_1_ru")
	x = 10 w.tick(10) T.eq(s.edge, nil)
	x = -9999 w.tick(10) T.eq(s.edge, "left") T.eq(s.arrow.on, true) T.eq(s.visible, true)
	n.sounds = 0 w.tick(500) T.eq(s.edge, "left") T.eq(s.leaving ~= nil, true)
	w.tick(300) T.eq(slot(w, 1), nil) T.eq(s.arrow.on, false) T.eq(s.name.text.on, false)
	w.npc(2, 5) w.npcs[1] = nil x = 500
	w.cb.on_phrase_callback("v\\joke_2", w.npcs[2]) w.tick() w.tick(200)
	T.eq(slot(w, 2).edge, nil) T.eq(slot(w, 2).arrow.on, false)
end)

T.test("between left and behind: a small sway doesn't change the edge", function()
	local w, s, n = away(nil, -5, 5.5)
	T.eq(s.edge, "left")
	n.x, n.z = -5.5, 5 w.tick(10) T.eq(s.edge, "left")
	n.x, n.z = -5, 2 w.tick(10) T.eq(s.edge, "down")
	n.x, n.z = -5, 5.5 w.tick(10) T.eq(s.edge, "down")
end)

T.test("several speakers at the same edge don't overlap", function()
	local w = world(FILES, LEN, { ["npcsub/offscreen"] = true, ["npcsub/max"] = 6 })
	for i = 1, 6 do w.cb.on_phrase_callback("v\\joke_1", w.npc(i, -i - 1)) end
	w.tick() w.tick(200)
	T.eq(slot(w, 6).edge, "down")
	no_overlap(w)
end)

T.test("far texts: fainter and one size smaller, each with its switch", function()
	local function far(mcm, x)
		local w = world(FILES, LEN, mcm)
		w.cb.on_phrase_callback("v\\joke_1", w.npc(1, x)) w.tick() w.tick(200)
		local s = slot(w, 1)
		return s.line.text.color.a, s.line.text.font, w, s
	end
	local a, f = far(nil, 3) T.eq(a, 255) T.eq(f, 18)
	a, f = far(nil, 15) T.eq(a >= 150 and a <= 156, true) T.eq(f, 16)
	a, f = far({ ["npcsub/far_faint"] = false }, 15) T.eq(a, 255) T.eq(f, 16)
	a, f = far({ ["npcsub/far_small"] = false, ["npcsub/font"] = "large" }, 15) T.eq(a < 160, true) T.eq(f, 25)
	a, f = far({ ["npcsub/font"] = "small" }, 15) T.eq(f, 16)
	local _, _, w, s = far(nil, 7.4) T.eq(s.line.text.font, 18) -- 0.49 of the distance: keeps the size it had
	w.npcs[1].x = 9 w.tick(300) T.eq(s.line.text.font, 16) T.eq(s.visible, true)
	w.npcs[1].x = 7.4 w.tick(300) T.eq(s.line.text.font, 16)
	w.npcs[1].x = 6 w.tick(300) T.eq(s.line.text.font, 18)
end)

T.test("a far text fades out from its own strength, without a jump", function()
	local w = world(FILES, LEN)
	local n = w.npc(1, 14)
	w.cb.on_phrase_callback("v\\joke_1", n) w.tick() w.tick(700)
	local full = slot(w, 1).line.text.color.a
	n.sounds = 0 w.tick(300) T.eq(slot(w, 1).line.text.color.a, full)
	w.tick(100) T.eq(math.abs(slot(w, 1).line.text.color.a - full / 2) <= 1, true)
end)

T.test("a recording that starts with a pause: no text until its first line", function()
	local w = world({ ["v\\late_1.ogg"] = true }, { ["v\\late_1"] = 3000 })
	w.lines["v\\late_"] = { ["1"] = { { len = 3000, id = "late", at = { 1500 } } } }
	w.cb.on_phrase_callback("v\\late_1", w.npc(1, 5)) w.tick() w.tick(1000)
	T.eq(w.texts(), "") T.eq(slot(w, 1), nil)
	w.tick(600) w.tick(100) T.eq(w.texts(), "T:late_1_ru")
end)

T.test("name of a speaker out of view: its own switch, apart from the name above the head", function()
	local _, s = away({ ["npcsub/offscreen_names"] = false, ["npcsub/names"] = true }, -1, 6)
	T.eq(s.edge, "left") T.eq(s.name.text.on, false) T.eq(s.arrow.on, true) T.eq(s.arrow.color.r, 235)
	T.eq(s.name_height, 0)
	_, s = away({ ["npcsub/names"] = true }, 5, 0)
	T.eq(s.edge, nil) T.eq(s.name.text.on, true)
end)

T.test("strength of far texts: the slider", function()
	for percent, want in pairs({ [20] = 51, [60] = 153, [100] = 255 }) do
		local w = world(FILES, LEN, { ["npcsub/far_alpha"] = percent })
		w.cb.on_phrase_callback("v\\joke_1", w.npc(1, 15)) w.tick() w.tick(200)
		T.eq(math.abs(slot(w, 1).line.text.color.a - want) <= 4, true)
	end
end)

T.test("speakers behind stand side by side, each on their own side, with their own arrow", function()
	local w = world(FILES, LEN, { ["npcsub/offscreen"] = true })
	for i, z in ipairs({ 0.3, 0, -0.3 }) do -- left, middle, right (the camera's right is -z)
		w.npc(i, -5).z = z
		w.cb.on_phrase_callback("v\\joke_1", w.npcs[i])
	end
	w.tick() w.tick(200)
	local a, b, c = slot(w, 1), slot(w, 2), slot(w, 3)
	for _, s in ipairs({ a, b, c }) do T.eq(s.edge, "down") T.eq(s.arrow.on, true) T.eq(s.top + s.box_height, a.top + a.box_height) end
	no_overlap(w)
	T.eq(a.left < c.left, true)
	w.npcs[1].z, w.npcs[3].z = 3, -3 w.tick(10) -- farther apart: each at their own place, in order
	T.eq(a.left + a.box_width < b.left and b.left + b.box_width < c.left, true)
	T.eq(math.abs(b.left + b.box_width / 2 - 512) < 1, true)
end)

T.test("a row that is full goes on above", function()
	local w = world(FILES, LEN, { ["npcsub/offscreen"] = true, ["npcsub/max"] = 6, ["npcsub/font"] = "large" })
	w.lines["v\\joke_"]["1"][1].id = "a1_a_long_text_that_needs_a_lot_of_room_in_a_row_at_the_bottom_edge"
	for i = 1, 6 do w.cb.on_phrase_callback("v\\joke_1", w.npc(i, -4 - i)) end
	w.tick() w.tick(200)
	no_overlap(w)
	for i = 1, 6 do local s = slot(w, i) T.eq(s.left >= 0 and s.left + s.box_width <= 1024 and s.top >= 0, true) end
end)

T.test("a speaker walks around the player: the text slides along the border without a jump", function()
	local w, s, n = away(nil, 5, 5)
	local seen, last, last_edge = {}, nil, nil
	for degrees = 50, 310 do
		local a = math.rad(degrees)
		n.x, n.z = 5 * math.cos(a), 5 * math.sin(a) -- ahead, left, behind, right
		w.stubs.game.world2ui = function() return { x = -9999, y = 0 } end
		w.tick(10)
		local x, y = s.left + s.box_width / 2, s.top + s.box_height / 2
		if s.edge ~= last_edge then seen[#seen + 1] = s.edge
		elseif last then T.eq(math.abs(x - last[1]) < 12 and math.abs(y - last[2]) < 12, true) end
		if s.edge == last_edge and last then
			if s.edge == "left" then T.eq(y >= last[2], true) elseif s.edge == "down" then T.eq(x >= last[1], true) else T.eq(y <= last[2], true) end
		end
		last, last_edge = { x, y }, s.edge
	end
	T.eq(table.concat(seen, " "), "left down right")
end)

-- 0.5.0 before its release: rounding made a text that had just made way "overlap" again, and the loop never ended
T.test("making way near the left end always ends", function()
	local w = world(FILES, LEN, { ["npcsub/offscreen"] = true })
	w.lines["v\\joke_"]["1"][1].id = "a1_a_text_nearly_as_wide_as_it_gets"
	local a, b = w.npc(1, -5), w.npc(2, -5)
	a.z, b.z = 3, 3
	w.cb.on_phrase_callback("v\\joke_1", a) w.tick() w.tick(100)
	w.cb.on_phrase_callback("v\\joke_1", b) w.tick() w.tick(200)
	-- widths as the game measures them, not whole numbers
	slot(w, 1).box_width, slot(w, 2).box_width = 226 + 1 / 3, 229 + 1 / 7
	jit.off() jit.flush()
	debug.sethook(function() error("endless loop") end, "", 50000000)
	local ok, why = pcall(function()
		for i = 0, 1500 do
			a.z = 3.4 + i * 0.00107 b.z = a.z + 0.05
			w.tick(1)
		end
	end)
	debug.sethook() jit.on()
	T.eq(ok or tostring(why), true)
	T.eq(slot(w, 1).edge, "down")
end)


-- 0.6.2
T.test("the point above the head is off screen, the head is not: the text stays, without an arrow", function()
	for _, off in ipairs({ true, false }) do
		local w = world(FILES, LEN, { ["npcsub/offscreen"] = off })
		w.stubs.game.world2ui = function(p) if p.y > 1.9 then return { x = -9999, y = 0 } end return { x = 500, y = 200 } end
		w.cb.on_phrase_callback("v\\joke_1", w.npc(1, 1)) w.tick() w.tick(200)
		T.eq(w.texts(), "T:a1_1_ru")
		T.eq(slot(w, 1).edge, nil)
		T.eq(slot(w, 1).top, 0)
	end
end)

-- 0.6.0
T.test("Sidorovich: his script's sound gets a text at once; the engine is never asked whether he talks", function()
	local w = world(FILES, LEN, { ["npcsub/meet"] = false })
	local n, trader = w.npc(1, 3), w.stubs.mob_trader.mob_trader
	n.active_sound_count = function() error("not for traders") end
	w.pick = "V\\joke_1"
	trader.reset_scheme({ object = n }) w.tick() w.tick(200)
	T.eq(w.texts(), "T:a1_1_ru")
	trader.reset_scheme({ object = n, quiet = true }) w.tick(1900) -- another animation, the voice goes on
	T.eq(w.texts(), "T:a1_2_ru")
	w.pick = "v\\other" -- a new sound without a text ends the old one
	trader.reset_scheme({ object = n }) w.tick(300)
	T.eq(w.texts(), "")
	w.pick = "v\\joke_3" -- the file itself, not the third one that exists
	trader.reset_scheme({ object = n }) w.tick(300)
	T.eq(w.texts(), "T:a3_1_ru")
	w.tick(4100) T.eq(w.texts(), "")
end)

T.test("HUD off with hud_draw 0: texts stay, with the option off they don't; an open window hides them", function()
	for on, text in pairs({ [true] = "T:a1_1_ru", [false] = "" }) do
		local w = world(FILES, LEN, { ["npcsub/no_hud"] = on })
		w.shown_hud, w.hud_draw_off = false, true
		w.cb.on_phrase_callback("v\\joke_1", w.npc(1, 5)) w.tick() w.tick(200)
		T.eq(w.texts(), text)
		w.window = true w.tick(300) T.eq(w.texts(), "")
	end
	local w = world(FILES, LEN)
	w.shown_hud = false -- hidden for another reason
	w.cb.on_phrase_callback("v\\joke_1", w.npc(1, 5)) w.tick() w.tick(200)
	T.eq(w.texts(), "")
end)

T.test("corners: a free one is never entered, the others are used", function()
	local CORNERS = { "top_left", "top_right", "bottom_left", "bottom_right" }
	for mask = 0, 15 do
		local set, used, bits = { ["npcsub/max"] = 6 }, {}, mask
		for _, c in ipairs(CORNERS) do set["npcsub/free_" .. c] = bits % 2 == 1 bits = math.floor(bits / 2) end
		for deg = 0, 355, 5 do
			for _, up in ipairs({ -9, 0, 9 }) do
				local a = math.rad(deg)
				local w = away(set, math.cos(a) * 5, math.sin(a) * 5, up)
				w.stubs.game.world2ui = function() return { x = -9999, y = 0 } end
				for id = 2, 3 do
					local n = w.npc(id, math.cos(a) * 5) n.z, n.y = math.sin(a) * 5, up
					w.cb.on_phrase_callback("v\\joke_1", n)
				end
				w.tick(300) w.tick(300)
				no_overlap(w)
				for id = 1, 3 do
					local s = slot(w, id)
					T.eq(s.left >= 0 and s.top >= 0 and s.left + s.box_width <= 1024 and s.top + s.box_height <= 768, true)
					local v = s.top < 80 and "top" or s.top + s.box_height > 608 and "bottom"
					local h = s.left < 150 and "left" or s.left + s.box_width > 874 and "right"
					if v and h then used[v .. "_" .. h] = true end
				end
			end
		end
		for _, c in ipairs(CORNERS) do T.eq(used[c] or false, not set["npcsub/free_" .. c]) end
	end
end)

T.test("defaults: names, 40 m, small text, speakers out of view", function()
	local w = world(FILES, LEN, { defaults = true })
	w.cb.on_phrase_callback("v\\joke_1", w.npc(1, 39))
	w.cb.on_phrase_callback("v\\joke_2", w.npc(2, -5)) w.tick() w.tick(200)
	T.eq(w.texts(), "T:a1_1_ru T:a3_1_ru")
	T.eq(slot(w, 1).name.text.on, true) T.eq(slot(w, 1).line.text.font, 16) T.eq(slot(w, 2).edge ~= nil, true)
end)

T.test("the car the player sits in does not hide a speaker", function()
	local w = world(FILES, LEN)
	w.car = {}
	w.cb.on_phrase_callback("v\\joke_1", w.npc(1, 5)) w.tick() w.tick(200)
	T.eq(w.texts(), "T:a1_1_ru")
end)

T.test("language: a Spanish game shows Spanish, English on request, never Russian", function()
	local function text(game_lang, lang)
		local w = world(FILES, LEN, { game_lang = game_lang, ["npcsub/lang"] = lang })
		w.cb.on_phrase_callback("v\\joke_1", w.npc(1, 5))
		w.tick()
		return w.texts()
	end
	T.eq(text("es", "auto"), "T:a1_1_es")
	T.eq(text("es", "en"), "T:a1_1_en")
	T.eq(text("es", "ru"), "T:a1_1_es")
	T.eq(text("en", "auto"), "T:a1_1_en")
	T.eq(text("en", "ru"), "T:a1_1_ru")
	T.eq(text("npcsub_game_language", "auto"), "T:a1_1_en")
end)

T.test("a speaker in view takes the place of a text at the screen edge, none of one in view", function()
	local w = world(FILES, LEN, { ["npcsub/offscreen"] = true })
	for i = 1, 3 do w.cb.on_phrase_callback("v\\joke_1", w.npc(i, -i - 1)) end
	w.tick() w.tick(200)
	w.cb.on_phrase_callback("v\\joke_2", w.npc(4, 2)) w.tick(300) w.tick(300)
	T.eq(w.texts(), "T:a1_1_ru T:a1_1_ru T:a3_1_ru")
	T.eq(slot(w, 3), nil) -- the farthest of those behind
	for i = 5, 7 do w.cb.on_phrase_callback("v\\joke_2", w.npc(i, 2 + i)) end
	w.tick(300) w.tick(300)
	T.eq(slot(w, 4) ~= nil and slot(w, 5) ~= nil and slot(w, 6) ~= nil, true)
	T.eq(slot(w, 7), nil)
end)

return T.run()
