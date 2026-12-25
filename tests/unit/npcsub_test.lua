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
		SetWndSize = function(s, p) s.w, s.h = p.x, p.y end, SetFont = function() end, SetTextColor = function(s, c) s.color = c end,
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
		GetARGB = function(a, r, g, b) return { a = a, r = r, g = g, b = b } end, game_object = { enemy = 2 }, CUIScriptWnd = {},
		GetFontLetterica16Russian = function() return 16 end, GetFontLetterica18Russian = function() return 18 end, GetFontLetterica25 = function() return 25 end,
		game = { world2ui = function(p) return { x = p.x < 0 and -9999 or w.by_distance and p.x * 200 or 500, y = w.screen_y or 300 } end, translate_string = function(s) return s == "npcsub_game_language" and "ru" or w.long or "T:" .. s end },
		level = { object_by_id = function(id) return w.npcs[id] end },
		device = function() return { cam_pos = vec(), width = w.screen_w or 1920, height = w.screen_h or 1080 } end,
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
		CScriptXmlInit = function() return { ParseFile = function() end, InitTextWnd = window, InitFrame = window } end,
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
				T.eq(a.top + a.box_height <= b.top or b.top + b.box_height <= a.top, true)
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

return T.run()
