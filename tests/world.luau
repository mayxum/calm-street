-- A made-up street that answers the natives the mod asks for. Goes in front of the script.
W = { t = 0, calls = {}, log = {}, e = {}, mem = buffer.create(0), sets = {}, cutscene = false, pause = false, fail = {}, unload = {}, mission = false }
local n = 0
function H(fields)
	n += 1
	local h = string.pack("<I4I4I4I4", n * 7919, 1, 2, 3)
	W.e[h] = fields
	fields.h = h
	return fields
end
local function v(e, k, d) local x = e and e[k]; if x == nil then return d end; return x end
local NONE = string.rep("\0", 16)
function person(f)
	f.kind = "ped"
	for k, d in { pop = 3, x = 5, y = 0, z = 0, fx = 1, fy = 0, foot = true, speed = 0, fights = {}, health = 200 } do if f[k] == nil then f[k] = d end end
	return H(f)
end
function vehicle(f)
	f.kind = "car"
	for k, d in { pop = 3, x = 0, y = 0, z = 0, fx = 1, fy = 0, speed = 0, class = 1 } do if f[k] == nil then f[k] = d end end
	return H(f)
end
me = person({ player = true, stars = 0, x = 0 })
local function E(h) return W.e[h] end
local function rec(name, ...) table.insert(W.calls, { name = name, t = W.t, ... }) end
N = {
	["PLAYER::PLAYER_PED_ID"] = function() return me.h end,
	["PLAYER::GET_PLAYER_INDEX"] = function() return 0 end,
	["MISC::_GET_PAUSE_STATE_FLAGS"] = function() return W.pause end,
	["ANIMSCENE::_IS_CUTSCENE_PLAYING"] = function() return W.cutscene end,
	["PED::IS_PED_SHOOTING"] = function(h) return v(E(h), "shooting", false) end,
	["PLAYER::IS_PLAYER_FREE_AIMING"] = function() return me.aims ~= nil end,
	["PLAYER::GET_ENTITY_PLAYER_IS_FREE_AIMING_AT"] = function(_, out) if not me.aims then return false end buffer.writestring(out, 0, me.aims.h) return true end,
	["PED::GET_VEHICLE_PED_IS_USING"] = function(h) local c = v(E(h), "car") return if c then c.h else NONE end,
	["PLAYER::_GET_PARTNER_PED"] = function() return if W.partner then W.partner.h else NONE end,
	["PLAYER::GET_PLAYER_WANTED_LEVEL"] = function() return me.stars end,
	["PED::IS_PED_JACKING"] = function() return me.jacks ~= nil end,
	["PED::GET_JACK_TARGET"] = function() return if me.jacks then me.jacks.h else NONE end,
	["ENTITY::_HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY_RECENTLY"] = function(h, by, ms, part) assert(part == 0) local at = (E(h).hits or {})[by] return at ~= nil and W.t - at <= ms / 1000 end,
	["ENTITY::GET_ENTITY_MODEL"] = function(h) return v(E(h), "model", "0x01") end,
	["LAW::IS_LAW_INCIDENT_ACTIVE"] = function(h, i, b) assert(h == me.h and i == 0) return v(me, "incident", me.stars > 0) end,
	["LAW::ARE_WITNESSES_ACTIVE"] = function(h) assert(h == me.h) return v(me, "witnesses", false) end,
	["ENTITY::GET_ENTITY_POPULATION_TYPE"] = function(h) return v(E(h), "pop", 0) end,
	["ENTITY::IS_ENTITY_A_PED"] = function(h) return v(E(h), "kind") == "ped" end,
	["ENTITY::DOES_ENTITY_EXIST"] = function(h) return E(h) ~= nil end,
	["ENTITY::IS_ENTITY_DEAD"] = function(h) return v(E(h), "dead", false) end,
	["ENTITY::GET_ENTITY_COORDS"] = function(h) local e = E(h) return e.x, e.y, e.z end,
	["ENTITY::GET_ENTITY_FORWARD_VECTOR"] = function(h) local e = E(h) return e.fx, e.fy, 0 end,
	["ENTITY::GET_ENTITY_SPEED"] = function(h) return E(h).speed end,
	["ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY"] = function(h) return not v(E(h), "blind", false) end,
	["ENTITY::_GET_ENTITIES_NEAR_POINT"] = function(x, y, z, r, set, kind) assert(kind == 2) local l = {} for h, e in W.e do if e.kind == "car" and math.sqrt((e.x - x) ^ 2 + (e.y - y) ^ 2) < r then table.insert(l, h) end end W.sets[set] = l return #l end,
	["ITEMSETS::CREATE_ITEMSET"] = function() W.nset = (W.nset or 0) + 1 W.sets[W.nset] = {} return W.nset end,
	["ITEMSETS::GET_ITEMSET_SIZE"] = function(s) return #W.sets[s] end,
	["ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET"] = function(i, s) return s * 1000 + i end,
	["ITEMSETS::DESTROY_ITEMSET"] = function(s) assert(W.sets[s]) W.sets[s] = nil end,
	["MISC::_GET_VEHICLE_FROM_INDEXED_ITEM"] = function(i) return W.sets[i // 1000][i % 1000 + 1] end,
	["VEHICLE::GET_PED_IN_VEHICLE_SEAT"] = function(h) local d = E(h).driver return if d then d.h else NONE end,
	["VEHICLE::IS_THIS_MODEL_A_BIKE"] = function(m) return m == "0xB1" end,
	["VEHICLE::IS_THIS_MODEL_A_BICYCLE"] = function(m) return m == "0xB2" end,
	["VEHICLE::GET_VEHICLE_CLASS"] = function(h) return E(h).class end,
	["PED::IS_PED_A_PLAYER"] = function(h) return v(E(h), "player", false) end,
	["PED::IS_PED_HUMAN"] = function(h) return not v(E(h), "animal", false) end,
	["PED::IS_PED_RAGDOLL"] = function(h) return v(E(h), "ragdoll", false) end,
	["PLAYER::IS_PLAYER_BEING_ARRESTED"] = function(h, b) assert(h == me.h and b == true) return v(me, "busted", false) end,
	["PED::IS_PED_ON_FOOT"] = function(h) return E(h).foot end,
	["PED::IS_PED_FLEEING"] = function(h) return v(E(h), "flees", false) end,
	["PED::IS_PED_INCAPACITATED"] = function(h) return v(E(h), "down", false) end,
	["PED::_IS_PED_A_COP"] = function(h) return v(E(h), "cop", false) end,
	["PED::IS_PED_IN_COMBAT"] = function(h, t) return E(h).fights[t] == true end,
	["PED::_IS_PED_TARGETTING_ENTITY"] = function(h, t) return v(E(h), "targets") == t end,
	["PED::_DID_PED_INITIATE_COMBAT"] = function(h) return v(E(h), "began", false) end,
	["WEAPON::IS_PED_ARMED"] = function(h, m) assert(m == 4) return v(E(h), "gun", false) end,
	["PED::GET_PED_NEARBY_PEDS"] = function(m, out)
		local l = {}
		for _, h in W.ghosts or {} do table.insert(l, h) end
		for h, e in W.e do if e.kind == "ped" and h ~= m and e.foot and #l < 32 then table.insert(l, h) end end
		if W.garbage then buffer.writeu32(out, 0, W.garbage) return end
		local b = buffer.create(0x28 + 16 * math.max(#l, 1))
		buffer.writeu32(b, 8, #l) buffer.writeu32(b, 12, 32) buffer.writeu32(b, 16, 16)
		for i, h in l do buffer.writestring(b, 0x28 + 16 * (i - 1), h) end
		if W.spoil then W.spoil(b) end
		W.mem = b
		buffer.writeu32(out, 0, 0x50000)
	end,
	["PED::_REMOVE_TARGET"] = function(h, t) rec("remove", h, t) local e = E(h) e.fights[t] = nil if e.targets == t then e.targets = nil end end,
	["TASK::CLEAR_PED_TASKS"] = function(h) rec("tasks", h) end,
	["TASK::TASK_ARREST_PED"] = function(h, t) rec("arrest", h, t) E(h).fights[t] = true end,
	["TASK::TASK_COMBAT_PED"] = function(h, t) rec("combat", h, t) E(h).fights[t] = true end,
	["TASK::SET_DRIVE_TASK_DRIVING_STYLE"] = function(h, s) rec("style", h, s) E(h).style = s end,
	["PED::SET_DRIVER_ABILITY"] = function(h, a) rec("ability", h, a) end,
	["PED::SET_DRIVER_AGGRESSIVENESS"] = function(h, a) rec("aggressive", h, a) end,
	["EVENT::SUPPRESS_AGITATION_EVENTS_NEXT_FRAME"] = function() rec("agitation") end,
}
local KINDS = { h = "string", u64 = "string", b = "boolean", i32 = "number", u32 = "number", f32 = "number", buf = "buffer" }
vise = {
	log = function(s) assert(#s <= 256, "a log line is too long") table.insert(W.log, s) end,
	perf = { now_ms = function() return W.t * 1000 end },
	memory = { read = function(at, len) if at < 0x50000 or at + len > 0x50000 + buffer.len(W.mem) then return nil end local b = buffer.create(len) buffer.copy(b, 0, W.mem, at - 0x50000, len) return b end },
	story = { is_mission_active = function() return W.mission end },
	on_tick = function(f) W.tick = f end,
	on_unload = function(f) W.unload = f end,
	native = {
		available = function() return true end,
		handle_valid = function(h) return type(h) == "string" and #h == 16 and h ~= NONE end,
		call = function(name, sig, ...)
			W.n = (W.n or 0) + 1
			if W.fail[name] then error("no answer") end
			local f = N[name] or error("not in the made-up street: " .. name)
			local args, i = { ... }, 0
			for k in string.gmatch(string.split(sig, "->")[1], "[^,]+") do
				for _ = 1, if k == "v3" then 3 else 1 do
					i += 1
					assert(type(args[i]) == (KINDS[k] or "number"), name .. ": argument " .. i .. " is not " .. k)
				end
			end
			assert(select("#", ...) == i, name .. ": number of arguments")
			return f(...)
		end,
	},
}
-- `by` hurts `who` now
function hurts(by, who) who.hits = who.hits or {} who.hits[by.h] = W.t end
function run(secs) for _ = 1, math.round(secs * 60) do W.t += 1 / 60 W.tick(1 / 60) end end
function got(name, who, other) local c = 0 for _, x in W.calls do if x.name == name and (not who or x[1] == who.h) and (not other or x[2] == (if type(other) == "table" then other.h else other)) then c += 1 end end return c end
do
