-- Calm Streets 0.2.5: people, drivers and police who only turn on you when you give them a reason.
-- For GTA VI 1.0.2.1 with VISE. Offline story mode. No menu, no keys, nothing on screen.
-- To remove it, delete this file. To change it, edit the values below and save.
-- Parts of the reading of nearby people come from Lively NPCs, Copyright (c) 2026 mirrox1337, MIT License:
-- see LICENSE-lively-npcs.txt in the project repository.

local PEOPLE = true -- street people don't pick fights with you for nothing
local HOT_HEADS = 10 -- this many in 100 keep their temper anyway, so the city keeps its edge (0: none)
local DRIVERS = true -- calmer, more careful drivers near you; not riders of motorbikes and bicycles
local KEEP_LANE = false -- EXPERIMENT, off: slower cars ahead of you are asked to stay in their lane while you drive fast.
-- No way of driving is known yet that does this in GTA VI, and a driver's own way can't be read, so not given back exactly.
local FAST = 18 -- for KEEP_LANE: what counts as fast, in metres a second (18 is about 65 km/h or 40 mph)
local POLICE = true -- police go after whoever attacked you, not after you, while you are not wanted

-- ---- nothing to change below ----------------------------------------------------------------------------------------

local VERSION = "0.2.5"
local STYLE = 0x104087 -- the way of driving that the game's own scripts give a wandering driver most often
local STYLE_KEEP = 262315 -- the experiment: GTA V's normal way without its bit for changing lanes; unproven here
local FRESH = 45 -- a fight is over when nobody has done anything for this many seconds
local NEAR_COP = 40 -- metres, for an attacker who shoots
local ARREST = 12 -- metres, for one who doesn't: from further away the order to arrest does nothing, others found

local clock, scan_at, cars_at, say_at = 0, 1, 1.25, 120
local shot_at, trouble_till = -1000, 0 -- when you last fired; until when you are the one causing trouble
local people = {} -- who -> { model, seen, and of the fight that is on: began ("them", "you" or nil), last, theirs, ... }
local drivers = {} -- driver -> when they were calmed
local held = {} -- driver -> { till, car }: until when they keep their lane
local sent = {} -- officer -> when they may be told something again
local killed = {} -- where you killed someone lately -> { x, y, z, at }, by who it was
local stood_down = {} -- officer -> { times, at }
local paused, resume_at = false, 0 -- a mission or cutscene is on, or was until just now: hands off everything
local story_near = true -- someone of a story's is near, or it isn't known: hands off what works on everyone
local my_car, my_car_at = nil, -1000 -- the last car you drove
local errors, error_at, stopped = 0, 0, false
local calls, seen_types = 0, {}
local count = { calmed = 0, drivers = 0, lanes = 0, arrests = 0, stand = 0, scans = 0, worst = 0, sum = 0, calls = 0, crashes = 0, kills = 0, looks = 0, quiet = 0 }

local said = {}
local function native(name, sig, ...)
	calls += 1
	local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
	if ok then
		return a, b, c
	end
	if not said[name] then
		said[name] = true
		vise.log(string.sub("calm_streets: goes on without " .. name .. ", and leaves alone what needs it: " .. tostring(a), 1, 250))
	end
	return nil
end
-- Without an answer neither `yes` nor `no` holds.
local function yes(name, sig, ...)
	return native(name, sig, ...) == true
end
local function no(name, sig, ...)
	return native(name, sig, ...) == false
end
local function entity(name, sig, ...)
	local e = native(name, sig, ...)
	return if vise.native.handle_valid(e) then e else nil
end
-- Someone who is there now, as opposed to a handle kept or read from a list.
local function real_ped(who)
	return vise.native.handle_valid(who)
		and yes("ENTITY::DOES_ENTITY_EXIST", "h->b", who)
		and yes("ENTITY::IS_ENTITY_A_PED", "h->b", who)
end
local function place(who)
	return native("ENTITY::GET_ENTITY_COORDS", "h,b->v3", who, false)
end
local function apart(a, b, c, x, y, z)
	return math.sqrt((a - x) ^ 2 + (b - y) ^ 2 + (c - z) ^ 2)
end
local function now_ms()
	return vise.perf.now_ms()
end
-- 0 to 99, always the same for the same one
local function own_number(who)
	local n = 7
	for i = 1, #who do
		n = (n * 31 + string.byte(who, i)) % 65521
	end
	return n % 100
end

-- The people near you: the game's own array that this native points to: how many (+0x08), room for how many (+0x0C),
-- the size of an entry (+0x10), and the entries from +0x28. nil when the array cannot be believed.
local function nearby(me)
	local out, list = buffer.create(16), {}
	native("PED::GET_PED_NEARBY_PEDS", "h,buf,i32->", me, out, -1)
	local at = buffer.readu32(out, 0) + buffer.readu32(out, 4) * 0x100000000
	if at < 0x10000 or at >= 0x7FFFFFFF0000 or at % 8 ~= 0 then
		return nil
	end
	local head = vise.memory.read(at, 0x28)
	if not head or buffer.len(head) < 0x28 or buffer.readu32(head, 0x10) ~= 16 then
		return nil
	end
	local n, room = buffer.readu32(head, 8), buffer.readu32(head, 12)
	if room ~= 32 or n > room then
		return nil
	end
	local bytes = if n > 0 then vise.memory.read(at + 0x28, n * 16) else buffer.create(0)
	if not bytes or buffer.len(bytes) < n * 16 then
		return nil
	end
	for i = 0, n - 1 do
		local who = buffer.readstring(bytes, i * 16, 16)
		if who ~= me and not table.find(list, who) and real_ped(who) then
			table.insert(list, who)
		end
	end
	return list
end

-- The vehicles round a point.
local function cars_near(x, y, z, r)
	local list = {}
	local set = native("ITEMSETS::CREATE_ITEMSET", "b->i32", true)
	if not set then
		return list
	end
	if native("ENTITY::_GET_ENTITIES_NEAR_POINT", "v3,f32,i32,i32->i32", x, y, z, r, set, 2) then
		local n = native("ITEMSETS::GET_ITEMSET_SIZE", "i32->i32", set) or 0
		for i = 0, math.min(n, 48) - 1 do
			local item = native("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET", "i32,i32->i32", i, set)
			local car = item and entity("MISC::_GET_VEHICLE_FROM_INDEXED_ITEM", "i32->h", item)
			if car then
				table.insert(list, car)
			end
		end
	end
	native("ITEMSETS::DESTROY_ITEMSET", "i32->", set)
	return list
end

-- The game's kind of someone: 1 to 6 of the street (6 is most people and drivers, as two other mods saw in play), 7 a story's, 8 a scene's.
local function kind(who)
	return native("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->u32", who)
end
-- Someone of the street: human, and neither a story's nor your partner. IS_ENTITY_A_MISSION_ENTITY is no help: others
-- saw it say yes for everyone in the street.
local function of_the_street(who, partner)
	local t = kind(who)
	return t ~= nil
		and t >= 1
		and t <= 6
		and who ~= partner
		and no("PED::IS_PED_A_PLAYER", "h->b", who)
		and yes("PED::IS_PED_HUMAN", "h->b", who)
end
local function sees(who, whom)
	return yes("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY", "h,h,b,b->b", who, whom, true, true)
end

-- You are causing trouble, and for so many seconds more.
local function trouble(secs)
	trouble_till = math.max(trouble_till, clock + secs)
end
-- You are not the one causing trouble.
local function quiet()
	return clock > trouble_till and clock - shot_at > 20
end
-- Whether `by` hurt `who` in the last second and a half. The game's "last one who hurt" never runs out, so it is not used.
-- nil: no answer.
local function hurt(who, by)
	return native("ENTITY::_HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY_RECENTLY", "h,h,i32,f32->b", who, by, 1500, 0)
end

-- What is known of someone. A fight that is over is forgotten: who began it says nothing about the next one.
local function known(who)
	local model = native("ENTITY::GET_ENTITY_MODEL", "h->u64", who)
	local p = people[who]
	if not p or p.model ~= model or clock - p.last > FRESH then
		p = { model = model, last = clock, theirs = -1000, calmed = 0, armed_at = -1000, officers = {}, sent = 0 }
		people[who] = p
	end
	p.seen = clock
	return p
end
-- You do something to this one. Hitting back at someone who attacks you is not starting it; going on after they stopped is.
local function provoke(who)
	local p = known(who)
	p.last = clock
	if p.began == "them" and clock - p.theirs < 8 then
		p.hit_back = true
	else
		p.began = "you"
		trouble(30)
	end
end
local function forget()
	for who, p in people do
		if clock - p.seen > 300 then
			people[who] = nil
		end
	end
	for who, at in drivers do
		if clock - at > 600 then
			drivers[who] = nil
		end
	end
	for who, at in sent do
		if clock > at then
			sent[who] = nil
		end
	end
	for who, s in stood_down do
		if clock - s.at > 120 then
			stood_down[who] = nil
		end
	end
end

-- Whom you threaten: every frame, because a shot is over in one.
local function watch_you(me)
	if yes("PED::IS_PED_SHOOTING", "h->b", me) then
		shot_at = clock
	end
	local you = native("PLAYER::GET_PLAYER_INDEX", "->i32")
	if you and yes("PLAYER::IS_PLAYER_FREE_AIMING", "i32->b", you) then
		local out = buffer.create(16)
		if yes("PLAYER::GET_ENTITY_PLAYER_IS_FREE_AIMING_AT", "i32,buf->b", you, out) then
			local who = buffer.readstring(out, 0, 16)
			if real_ped(who) then
				provoke(who)
			end
		end
	end
end

-- One officer. `attacker` is whoever attacked you, or nil when enough officers see to that one already.
local function officer(cop, me, attacker, at, armed)
	if clock < (sent[cop] or 0) then
		return
	end
	local fighting = native("PED::IS_PED_IN_COMBAT", "h,h->b", cop, me)
	local aiming = native("PED::_IS_PED_TARGETTING_ENTITY", "h,h,b->b", cop, me, true)
	if fighting == nil or aiming == nil then
		return
	end
	local on_you = fighting or aiming
	if on_you and armed then
		return -- with a gun in your hand they have their reasons
	end
	if attacker and (attacker.p.officers[cop] or attacker.p.sent < 2) then
		local who, p = attacker.who, attacker.p
		local x, y, z = place(who)
		local shoots = yes("WEAPON::IS_PED_ARMED", "h,i32->b", who, 4) and yes("PED::IS_PED_SHOOTING", "h->b", who)
		if
			x
			and apart(x, y, z, at[1], at[2], at[3]) < (if shoots then NEAR_COP else ARREST)
			and no("PED::IS_PED_IN_COMBAT", "h,h->b", cop, who)
			and sees(cop, who)
		then
			if on_you then
				native("PED::_REMOVE_TARGET", "h,h->", cop, me)
			end
			if shoots then
				native("TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->", cop, who, 0, 0, 0, 0)
			else
				native("TASK::TASK_ARREST_PED", "h,h->", cop, who)
			end
			if not p.officers[cop] then
				p.officers[cop] = true
				p.sent += 1
			end
			sent[cop] = clock + 10
			count.arrests += 1
			return
		end
	end
	if on_you then
		local s = stood_down[cop] or { times = 0, at = clock }
		if s.times < 2 then
			s.times += 1
			s.at = clock
			stood_down[cop] = s
			sent[cop] = clock + 4
			native("PED::_REMOVE_TARGET", "h,h->", cop, me)
			native("TASK::CLEAR_PED_TASKS", "h,b,b->", cop, false, false)
			count.stand += 1
		end
	end
end

-- The car you drive, as opposed to one you only sit in or walk up to.
local function driven(me)
	local car = entity("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false)
	return if car and entity("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", car, -1) == me then car else nil
end

local function scan_people(me)
	story_near = true
	local partner = native("PLAYER::_GET_PARTNER_PED", "->h")
	local stars = native("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", me)
	local near = nearby(me)
	if not partner or not stars or not near then
		return
	end
	if stars > 0 then
		trouble(30) -- who is angry when the stars are gone may still have a reason
	end
	if yes("ENTITY::IS_ENTITY_DEAD", "h->b", me) or yes("PLAYER::IS_PLAYER_BEING_ARRESTED", "h,b->b", me, true) then
		trouble(10)
		return
	end
	local car = driven(me)
	if car then
		if car ~= my_car then
			trouble(30) -- it may be someone's
		end
		my_car, my_car_at = car, clock
	end
	local mine = if clock - my_car_at < 3 then my_car else nil
	if yes("PED::IS_PED_JACKING", "h->b", me) then
		local victim = entity("PED::GET_JACK_TARGET", "h->h", me)
		if victim and real_ped(victim) then
			provoke(victim)
		end
	end

	-- first what happened, to everyone, and only then what to do about it
	local cops, others, story = {}, {}, false
	for _, who in near do
		local t = kind(who)
		if t then
			seen_types[t] = (seen_types[t] or 0) + 1
		end
		if who ~= partner and (t == nil or t == 7 or t == 8) then
			story = true
		end
		local cop = native("PED::_IS_PED_A_COP", "h->b", who)
		if cop == nil or not of_the_street(who, partner) then
			continue
		end
		local by_you, by_car = hurt(who, me), false
		if mine then
			by_car = hurt(who, mine)
		end
		if cop then
			if by_you or by_car then
				provoke(who)
			end
			if no("ENTITY::IS_ENTITY_DEAD", "h->b", who) then
				table.insert(cops, who)
			end
			continue
		end
		local struck = hurt(me, who)
		local mad = native("PED::IS_PED_IN_COMBAT", "h,h->b", who, me)
		if by_you == nil or by_car == nil or struck == nil or mad == nil then
			continue -- who did what isn't known, so nothing is done about them
		end
		local hit = by_you or by_car
		struck = struck
			or (
				mad
				and yes("PED::IS_PED_SHOOTING", "h->b", who)
				and yes("PED::_IS_PED_TARGETTING_ENTITY", "h,h,b->b", who, me, true)
			)
		local p = known(who)
		if hit and not (struck and not p.began) then
			provoke(who)
			hit = false
		end
		table.insert(others, { who = who, p = p, mad = mad, struck = struck, hit = hit })
	end
	story_near = story

	-- Where you killed someone, people and police have their reasons for ten minutes, also when you come back later.
	for _, o in others do
		if o.p.began == "you" and not killed[o.who] and yes("ENTITY::IS_ENTITY_DEAD", "h->b", o.who) then
			local x, y, z = place(o.who)
			if x then
				killed[o.who] = { x, y, z, clock }
				count.kills += 1
			end
		end
	end
	if next(killed) then
		local x, y, z = place(me)
		for who, k in killed do
			if clock - k[4] > 600 then
				killed[who] = nil
			elseif not x or apart(x, y, z, k[1], k[2], k[3]) < 80 then
				trouble(10)
			end
		end
	end

	local attacker
	for _, o in others do
		local who, p = o.who, o.p
		if o.struck and not p.began then
			-- both of you hit out since the last look: the game knows who began
			local they = quiet() and (not o.hit or (o.mad and yes("PED::_DID_PED_INITIATE_COMBAT", "h->b", who)))
			p.began = if they then "them" else "you"
			p.start = clock - 2
			if o.hit then
				p.theirs = clock
				provoke(who)
			end
		elseif o.mad and not p.began and not quiet() then
			p.began = "you" -- they are angry about what you are doing; that they are angry alone doesn't make them the attacker
		end
		if o.mad or o.struck then
			p.last, p.theirs = clock, clock
		end
		if p.began == "them" then
			-- shooting at someone who has no gun, or no longer has one, is no self-defence
			if yes("WEAPON::IS_PED_ARMED", "h,i32->b", who, 4) then
				p.armed_at = clock
			end
			if shot_at >= p.start and shot_at > p.armed_at + 1 then
				p.excess = true
			end
			-- nor is killing them
			if
				not attacker
				and not p.excess
				and no("ENTITY::IS_ENTITY_DEAD", "h->b", who)
				and no("PED::IS_PED_INCAPACITATED", "h->b", who)
			then
				attacker = o
			end
		end
	end

	count.looks += 1
	if quiet() then
		count.quiet += 1
	end
	if PEOPLE and stars == 0 and quiet() then
		for _, o in others do
			local who, p = o.who, o.p
			if
				o.mad
				and p.began ~= "you"
				and not p.hit_back
				and p.calmed < 2
				and own_number(who) >= HOT_HEADS
				and no("ENTITY::IS_ENTITY_DEAD", "h->b", who)
				and yes("PED::IS_PED_ON_FOOT", "h->b", who)
				and no("PED::IS_PED_RAGDOLL", "h->b", who)
				and no("WEAPON::IS_PED_ARMED", "h,i32->b", who, 4) -- guards, shopkeepers and gangs have their reasons
			then
				p.calmed += 1
				count.calmed += 1
				native("PED::_REMOVE_TARGET", "h,h->", who, me)
				native("TASK::CLEAR_PED_TASKS", "h,b,b->", who, false, false)
			end
		end
	end

	-- The police are only told something when someone surely attacked you, and nothing is open against you: no stars, no
	-- case, no witness on the way to report you, and no trouble of your making.
	if
		not POLICE
		or not attacker
		or stars ~= 0
		or clock <= trouble_till
		or (clock - shot_at <= 20 and shot_at < attacker.p.start) -- shooting back at a gun is no reason to be left alone
		or not no("LAW::IS_LAW_INCIDENT_ACTIVE", "h,i32,b->b", me, 0, false)
		or not no("LAW::ARE_WITNESSES_ACTIVE", "h->b", me)
	then
		return
	end
	local armed = not no("WEAPON::IS_PED_ARMED", "h,i32->b", me, 4)
	for _, cop in cops do
		local x, y, z = place(cop)
		if x and yes("PED::IS_PED_ON_FOOT", "h->b", cop) then
			officer(cop, me, attacker, { x, y, z }, armed)
		end
	end
end

-- Back to an ordinary way of driving, if they still are an ordinary driver of the same car.
local function let_go(driver)
	local h = held[driver]
	held[driver] = nil
	if
		real_ped(driver)
		and of_the_street(driver, nil)
		and entity("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", h.car, -1) == driver
	then
		native("TASK::SET_DRIVE_TASK_DRIVING_STYLE", "h,u32->", driver, STYLE)
	end
end
local function let_all_go()
	for driver in held do
		let_go(driver)
	end
end

-- Motorbikes and bicycles: their riders keep the game's own way of riding. Without an answer it isn't known, so hands off too.
local function no_bike(car)
	local model = native("ENTITY::GET_ENTITY_MODEL", "h->u64", car)
	return model ~= nil
		and no("VEHICLE::IS_THIS_MODEL_A_BIKE", "u64->b", model)
		and no("VEHICLE::IS_THIS_MODEL_A_BICYCLE", "u64->b", model)
end

local function scan_cars(me)
	local mine = if KEEP_LANE then driven(me) else nil
	local speed = if mine then native("ENTITY::GET_ENTITY_SPEED", "h->f32", mine) or 0 else 0
	local fast = speed > FAST
	local holding = 0
	for driver, h in held do
		if not fast or clock > h.till then
			let_go(driver)
		else
			holding += 1
		end
	end
	local x, y, z = place(me)
	local fx, fy = native("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", mine or me)
	local partner = native("PLAYER::_GET_PARTNER_PED", "->h")
	if not x or not fx or not partner then
		return
	end
	local ahead = if fast then 60 else 0
	local last = if clock - my_car_at < 3 then my_car else nil
	local riding = entity("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false)
	for _, car in cars_near(x + fx * ahead, y + fy * ahead, z, if fast then 75 else 50) do
		if car == riding then
			continue
		end
		local driver = entity("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", car, -1)
		-- you hit their car: whoever gets out angry has a reason
		if car ~= last and (hurt(car, me) or (last and hurt(car, last))) then
			trouble(30)
			count.crashes += 1
			if driver and driver ~= me and real_ped(driver) then
				provoke(driver)
			end
		end
		if not driver or driver == me or (drivers[driver] and not fast) then
			continue
		end
		local class = native("VEHICLE::GET_VEHICLE_CLASS", "h->u32", car)
		if
			class == nil
			or class == 18 -- ambulances and fire engines
			or not real_ped(driver)
			or not of_the_street(driver, partner)
			or not no("PED::_IS_PED_A_COP", "h->b", driver)
			or not no("ENTITY::IS_ENTITY_DEAD", "h->b", driver)
			or not no("PED::IS_PED_FLEEING", "h->b", driver)
			or not no("PED::IS_PED_IN_COMBAT", "h,h->b", driver, me)
			or not no_bike(car)
		then
			continue
		end
		if DRIVERS and not drivers[driver] then
			drivers[driver] = clock
			native("PED::SET_DRIVER_ABILITY", "h,f32->", driver, 1)
			native("PED::SET_DRIVER_AGGRESSIVENESS", "h,f32->", driver, own_number(driver) / 400) -- 0 to a quarter
			count.drivers += 1
		end
		if fast and (held[driver] or holding < 12) then
			local a, b, c = place(car)
			local gx, gy = native("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", car)
			local theirs = native("ENTITY::GET_ENTITY_SPEED", "h->f32", car)
			if a and gx and theirs then
				local dx, dy = a - x, b - y
				local along, aside = dx * fx + dy * fy, math.abs(dx * fy - dy * fx)
				-- your lane and the ones beside it, the same way, slower than you
				if along > 6 and along < 120 and aside < 6 and math.abs(c - z) < 6 and gx * fx + gy * fy > 0.9 and theirs < speed then
					if not held[driver] then
						native("TASK::SET_DRIVE_TASK_DRIVING_STYLE", "h,u32->", driver, STYLE_KEEP)
						holding += 1
						count.lanes += 1
					end
					held[driver] = { till = clock + 3, car = car }
				end
			end
		end
	end
end

-- true: a mission or cutscene is on. false: surely none. nil: not known.
local function story_on()
	local story, mission = vise.story, nil
	if type(story) == "table" and type(story.is_mission_active) == "function" then
		local ok, on = pcall(story.is_mission_active)
		mission = if ok then on else nil
	end
	local scene = native("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b")
	if mission == true or scene == true then
		return true
	end
	return if mission == false and scene == false then false else nil
end
-- Whether to do nothing at all now: in a mission or cutscene, while that isn't known, and for three seconds after.
local function hands_off()
	local on = story_on()
	if on ~= false then
		resume_at = clock + 3
		if on then
			trouble(20) -- who is angry right after it has reasons this script didn't see
		end
		if not paused then
			paused = true
			vise.log("calm_streets: paused, " .. (if on then "mission or cutscene" else "can't tell whether a mission is on"))
			people, sent, stood_down, my_car = {}, {}, {}, nil
			let_all_go()
		end
	elseif paused and clock >= resume_at then
		paused = false
		vise.log("calm_streets: goes on")
	end
	return paused
end

local function say()
	local c, types = count, {}
	for t, n in seen_types do
		table.insert(types, t .. ":" .. n)
	end
	table.sort(types)
	vise.log(string.format(
		"calm_streets: %d min: %d fights ended, %d drivers calmed, %d kept their lane; police: %d sent to attackers, %d stood down; scan %.2f ms, longest %.2f, most calls %d",
		clock // 60, c.calmed, c.drivers, c.lanes, c.arrests, c.stand, c.sum / math.max(c.scans, 1), c.worst, c.calls
	))
	vise.log(string.format(
		"calm_streets: you gave no reason %d%% of the time; looks that saw a car you hit: %d, people you killed: %d",
		100 * c.quiet // math.max(c.looks, 1), c.crashes, c.kills
	))
	-- which kinds of people the game says are near you; only 1 to 6 are ever touched
	vise.log(string.sub("calm_streets: kinds of people seen: " .. table.concat(types, " "), 1, 250))
end

vise.on_tick(function(dt)
	if stopped or not vise.native.available() then
		return
	end
	local me = entity("PLAYER::PLAYER_PED_ID", "->h")
	if not me or not no("MISC::_GET_PAUSE_STATE_FLAGS", "->b") then
		return
	end
	if clock == 0 then
		vise.log("calm_streets: running " .. VERSION)
	end
	clock += math.clamp(dt, 0, 0.25) -- shorter than the time between scans, so that a slow frame skips neither kind
	local ok, why = pcall(function()
		if hands_off() then
			return
		end
		watch_you(me)
		-- the small stuff people get worked up about, such as you standing too close; for one frame only. It works on
		-- everyone, so not while a story may need someone to get worked up.
		if PEOPLE and not story_near and quiet() then
			native("EVENT::SUPPRESS_AGITATION_EVENTS_NEXT_FRAME", "->")
		end
		local began, before = now_ms(), calls
		if clock >= scan_at then
			scan_at = clock + 0.5
			if PEOPLE or POLICE then
				scan_people(me)
			end
			forget()
		elseif clock >= cars_at then
			cars_at = clock + 0.5
			scan_cars(me)
		else
			return
		end
		local ms = now_ms() - began
		count.scans += 1
		count.sum += ms
		count.worst = math.max(count.worst, ms)
		count.calls = math.max(count.calls, calls - before)
	end)
	if not ok then
		-- three within a minute, not three in a whole evening
		errors = if clock - error_at > 60 then 1 else errors + 1
		error_at = clock
		stopped = errors >= 3
		vise.log(string.sub("calm_streets: " .. (if stopped then "stops until the next start: " else "") .. tostring(why), 1, 250))
		if stopped then
			pcall(let_all_go)
		end
	end
	if clock >= say_at then
		say_at = clock + 600
		say()
	end
end)

if type(vise.on_unload) == "function" then
	vise.on_unload(function(reason)
		if reason == "shutdown" then -- the game closes: no native answers any more
			return
		end
		let_all_go()
	end)
end
