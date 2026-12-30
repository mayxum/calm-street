end
-- One case a run: CASE is set by run.sh. Someone who is no hot head, and someone who is.
local function number(h) local k = 7 for i = 1, #h do k = (k * 31 + string.byte(h, i)) % 65521 end return k % 100 end
local function calm_one(f) while true do local p = person(f) if number(p.h) >= 10 then return p end W.e[p.h] = nil f = table.clone(f) end end
local function hot_one(f) while true do local p = person(f) if number(p.h) < 10 then return p end W.e[p.h] = nil f = table.clone(f) end end
local function mad(f) f.fights = { [me.h] = true } return f end
local function eq(a, b, what) if a ~= b then error(what .. ": " .. tostring(a) .. ", not " .. tostring(b), 2) end end
local C = {}
function C.calms_for_nothing() local p = calm_one(mad({})) run(2) eq(got("remove", p, me), 1, "target") eq(got("tasks", p), 1, "tasks") end
function C.hot_head_stays() local p = hot_one(mad({})) run(5) eq(got("remove", p), 0, "times") end
function C.you_aimed() local p = calm_one({}) me.aims = p run(1) me.aims = nil p.fights[me.h] = true run(60) eq(got("remove", p), 0, "times") end
function C.you_stole_the_car() local p = calm_one({}) me.jacks = p run(1) me.jacks = nil p.fights[me.h] = true run(60) eq(got("remove", p), 0, "times") end
function C.wanted() me.stars = 1 local p = calm_one(mad({})) run(5) eq(got("remove", p), 0, "times") end
function C.pause() W.pause = true calm_one(mad({})) run(5) eq(#W.calls, 0, "calls") end
local function road(f) local d = person({ foot = false }) f.driver = d local c = vehicle(f) d.car = c return d, c end
function C.drivers_once() local d = road({ x = 20 }) run(5) eq(got("ability", d), 1, "ability") eq(got("aggressive", d), 1, "aggressive") eq(got("style"), 0, "lanes") for _, x in W.calls do if x.name == "aggressive" then assert(x[2] >= 0 and x[2] <= 0.25) end end end
local function fast() local car = vehicle({ driver = me, speed = 40 }) me.car = car me.foot = false return car end
-- Attacks you, and goes on: a blow every second.
local function attacks(p, secs) p.fights[me.h] = true for _ = 1, secs or 1 do hurts(p, me) run(1) end end
local function cop(f) f = f or {} f.cop = true f.x = f.x or 10 return person(f) end
function C.twice_at_most() local p = calm_one(mad({})) for _ = 1, 6 do p.fights[me.h] = true run(2) end eq(got("remove", p), 2, "times") end
function C.you_hit_first() local p = calm_one({}) hurts(me, p) run(1) p.fights[me.h] = true run(40) eq(got("remove", p), 0, "times") end
function C.you_rammed() local car = vehicle({ driver = me }) me.car = car local p = calm_one({}) hurts(car, p) run(1) p.fights[me.h] = true run(40) eq(got("remove", p), 0, "times") end
function C.someone_else_drove() local car = vehicle({ driver = person({ foot = false }) }) me.car = car local p = calm_one(mad({})) hurts(car, p) run(2) eq(got("remove", p), 1, "times") end
function C.you_fired() me.shooting = true run(1) me.shooting = false local p = calm_one(mad({})) run(15) eq(got("remove", p), 0, "times") eq(got("agitation"), 0, "small stuff") end
function C.not_story_people() for _, f in { { pop = 7 }, { animal = true }, { pop = 0 }, { pop = 9 }, { pop = 8 } } do calm_one(mad(f)) end W.partner = calm_one(mad({})) run(5) eq(got("remove"), 0, "times") end
-- who began, fight by fight
function C.new_fight_new_judgement() local p = hot_one({}) local c = cop() attacks(p, 2) assert(got("arrest", c, p) >= 1, "first") p.fights = {} run(60) local n = got("arrest") hurts(me, p) run(1) p.fights[me.h] = true c.targets = me.h attacks(p, 20) eq(got("arrest"), n, "you began the second") eq(got("remove", c), 0, "gun off you") end
function C.your_old_fault_is_forgotten() local p = hot_one({}) local c = cop() hurts(me, p) run(60) attacks(p, 2) eq(got("arrest", c, p), 1, "arrest") end
function C.old_blows_do_not_count() local p = hot_one({}) local c = cop() hurts(p, me) run(0.9) hurts(me, p) p.hits[me.h] = -100 me.hits[p.h] = -100 run(60) p.fights[me.h] = true local n = got("arrest") run(5) eq(got("arrest"), n, "arrest") end
function C.anger_is_no_attack() hot_one(mad({})) local c = cop({ targets = me.h }) run(20) eq(got("arrest"), 0, "arrest") eq(got("remove", c), 0, "gun off you") end
function C.going_on_after_they_stopped() local p = hot_one({}) local c = cop({ blind = true }) attacks(p, 2) p.fights = {} run(12) hurts(me, p) run(1) c.blind = nil run(20) eq(got("arrest"), 0, "arrest") end
function C.hitting_back_is_fine() local p = hot_one({}) local c = cop({ blind = true }) attacks(p, 2) hurts(me, p) run(1) c.blind = nil run(1) eq(got("arrest", c, p), 1, "arrest") end
function C.both_hit_they_began() local p = hot_one(mad({ began = true })) hurts(p, me) hurts(me, p) local c = cop() run(2) eq(got("arrest", c, p), 1, "arrest") end
function C.both_hit_unclear() local p = hot_one(mad({})) hurts(p, me) hurts(me, p) cop() run(20) eq(got("arrest"), 0, "arrest") end
function C.provoking_goes_on() local p = hot_one({}) for _ = 1, 40 do hurts(me, p) run(1) end local q = hot_one({}) local c = cop() attacks(q, 5) eq(got("arrest"), 0, "arrest") end
function C.same_look_provocation() local q, p = calm_one(mad({})), calm_one({}) hurts(me, p) run(3) eq(got("remove"), 0, "calmed while you hit someone") end
-- shooting and killing
function C.gun_on_unarmed() local p = hot_one({}) local c = cop({ blind = true }) attacks(p, 1) me.shooting = true run(0.5) me.shooting = false c.blind = nil attacks(p, 40) eq(got("arrest"), 0, "arrest") end
function C.gun_on_gun() local p = hot_one({ gun = true }) local c = cop({ blind = true }) attacks(p, 1) me.shooting = true run(0.5) me.shooting = false c.blind = nil attacks(p, 2) eq(got("arrest", c, p), 1, "arrest") end
function C.gun_thrown_away() local p = hot_one({ gun = true }) local c = cop({ blind = true }) attacks(p, 1) p.gun = false attacks(p, 3) me.shooting = true run(0.5) me.shooting = false c.blind = nil attacks(p, 40) eq(got("arrest"), 0, "arrest") end
function C.killed() local p = hot_one({ gun = true }) local c = cop({ blind = true }) attacks(p, 1) p.dead = true p.fights = {} c.blind = nil c.targets = me.h run(20) eq(got("arrest"), 0, "arrest") eq(got("remove", c), 0, "gun off you") end
-- police
function C.cop_takes_attacker() local p = hot_one({ x = 6 }) local c = cop({ targets = me.h }) attacks(p, 3) eq(got("remove", c, me), 1, "gun off you") eq(got("arrest", c, p), 1, "arrest") end
function C.cop_blind() local p = hot_one({}) local c = cop({ blind = true }) attacks(p, 3) eq(got("arrest", c), 0, "arrest") end
function C.cop_shoots_back() local p = hot_one({ gun = true, shooting = true }) local c = cop() attacks(p, 3) eq(got("combat", c, p), 1, "combat") end
function C.shots_that_miss() local p = hot_one(mad({ gun = true, shooting = true, targets = me.h })) local c = cop() run(3) eq(got("combat", c, p), 1, "combat") end
function C.two_cops_a_fight() local p = hot_one({}) local l = {} for i = 1, 5 do l[i] = cop({ x = 10 + i }) end for _ = 1, 40 do attacks(p, 1) for _, c in l do c.fights = {} end end local n = 0 for _, c in l do if got("arrest", c) > 0 then n += 1 end end eq(n, 2, "officers") end
function C.cop_stands_down() local p = hot_one({}) local c = cop({ targets = me.h, blind = true }) attacks(p, 3) eq(got("remove", c, me), 1, "gun off you") eq(got("tasks", c), 1, "tasks") end
function C.cop_without_attacker() local c = cop({ targets = me.h }) run(30) eq(got("remove", c), 0, "gun off you") end
function C.cop_gun_in_hand() me.gun = true local p = hot_one({}) local c = cop({ targets = me.h }) attacks(p, 10) eq(got("remove", c), 0, "gun off you") eq(got("arrest", c), 0, "arrest") end
function C.cop_when_wanted() me.stars = 2 local p = hot_one({}) local c = cop({ targets = me.h, fights = { [me.h] = true } }) attacks(p, 10) eq(got("remove"), 0, "gun off you") eq(got("arrest"), 0, "arrest") end
function C.case_before_stars() me.incident = true local p = hot_one({}) local c = cop({ targets = me.h }) attacks(p, 10) eq(got("remove"), 0, "gun off you") eq(got("arrest"), 0, "arrest") end
function C.witness_before_stars() me.witnesses = true local p = hot_one({}) local c = cop({ targets = me.h }) attacks(p, 10) eq(got("remove"), 0, "gun off you") eq(got("arrest"), 0, "arrest") end
function C.you_hit_the_cop() local p = hot_one({}) local c = cop({ targets = me.h, blind = true }) hurts(me, c) attacks(p, 10) eq(got("remove"), 0, "gun off you") end
function C.most_people_are_type_6() local p = calm_one(mad({ pop = 6 })) local d = road({ x = 20 }) d.pop = 6 run(2) eq(got("remove", p, me), 1, "target") eq(got("ability", d), 1, "driver") end
function C.type_6_officer() local p = hot_one({ pop = 6 }) local c = cop({ pop = 6 }) attacks(p, 1) eq(got("arrest", c, p), 1, "arrest") end
function C.type_6_rests_in_a_mission() W.mission = true calm_one(mad({ pop = 6 })) local d = road({ x = 20 }) d.pop = 6 run(5) eq(got("remove") + got("ability"), 0, "touched") end
-- you ran someone over and come back to the place
local function ran_over(f) local car = vehicle({ driver = me }) me.car = car local p = calm_one(f or {}) hurts(car, p) p.dead = true run(1) me.car = nil return p end
function C.back_at_the_body() ran_over() me.x = 500 run(60) me.x = 0 run(1) W.calls = {} calm_one(mad({})) run(10) eq(got("remove"), 0, "calmed") eq(got("agitation"), 0, "small stuff") end
function C.body_no_longer_listed() local p = ran_over() W.e[p.h] = nil run(120) W.calls = {} calm_one(mad({})) run(10) eq(got("remove"), 0, "calmed") end
function C.far_from_the_body() ran_over() me.x = 500 run(60) local q = calm_one(mad({ x = 505 })) run(5) eq(got("remove", q, me), 1, "calmed") end
function C.body_after_ten_minutes() ran_over() run(640) local q = calm_one(mad({})) run(5) eq(got("remove", q, me), 1, "calmed") end
function C.someone_elses_body() calm_one({ dead = true }) run(2) local q = calm_one(mad({})) run(5) eq(got("remove", q, me), 1, "calmed") end
function C.police_at_your_body() ran_over() run(60) local q = hot_one({}) local c = cop({ targets = me.h }) attacks(q, 5) eq(got("arrest"), 0, "arrest") eq(got("remove", c), 0, "gun off you") end
-- reasons to be angry that the script must see
function C.crashed_into_their_car() local mine = vehicle({ driver = me }) me.car = mine run(40) local d = calm_one({ foot = false }) local c = vehicle({ x = 6, driver = d }) d.car = c hurts(mine, c) run(1) c.driver = nil d.car = nil d.foot = true d.fights[me.h] = true run(60) eq(got("remove", d), 0, "calmed") end
function C.crash_they_are_out_already() local mine = vehicle({ driver = me }) me.car = mine run(40) local c = vehicle({ x = 6 }) hurts(mine, c) run(0.6) calm_one(mad({})) run(20) eq(got("remove"), 0, "calmed") end
function C.beat_on_their_car() run(40) local c = vehicle({ x = 6 }) hurts(me, c) run(0.6) calm_one(mad({})) run(20) eq(got("remove"), 0, "calmed") end
function C.no_crash_no_reason() local mine = vehicle({ driver = me }) me.car = mine run(40) vehicle({ x = 6, driver = person({ foot = false }) }) local q = calm_one(mad({})) run(2) eq(got("remove", q, me), 1, "calmed") end
function C.took_a_parked_car() run(5) me.car = vehicle({ driver = me }) run(1) calm_one(mad({})) run(20) eq(got("remove"), 0, "calmed") end
function C.gunman_is_left_alone() calm_one(mad({ gun = true })) run(10) eq(got("remove"), 0, "calmed") eq(got("tasks"), 0, "tasks") end
function C.on_the_ground() calm_one(mad({ ragdoll = true })) run(10) eq(got("tasks"), 0, "tasks") end
function C.just_lost_the_stars() me.stars = 2 run(60) calm_one(mad({})) run(1) me.stars = 0 run(60) eq(got("remove"), 0, "calmed") end
function C.you_are_dead() me.dead = true calm_one(mad({})) run(5) eq(#W.calls, 0, "calls") end
function C.you_are_arrested() me.busted = true calm_one(mad({})) local c = cop({ targets = me.h }) run(5) eq(got("remove"), 0, "calmed") eq(got("tasks", c), 0, "officer") end
function C.officer_too_far_to_arrest() local p = hot_one({}) local c = cop({ x = 30 }) attacks(p, 5) eq(got("arrest", c), 0, "arrest") end
function C.officer_far_from_a_gunman() local p = hot_one({ gun = true, shooting = true }) local c = cop({ x = 30 }) attacks(p, 2) eq(got("combat", c, p), 1, "combat") end
function C.taxi_you_ride_in() local d = person({ foot = false }) local t = vehicle({ driver = d }) d.car = t me.car = t run(5) eq(got("ability", d), 0, "ability") end
function C.mission_cop() local p = hot_one({}) local c = cop({ pop = 7, targets = me.h }) attacks(p, 5) eq(got("remove", c), 0, "gun off you") eq(got("arrest", c), 0, "arrest") end
-- crimes are the game's: it can only drop all or none of what you did to someone, a robbery too
function C.no_crime_native() for _, stars in { 0, 1, 2 } do me.stars = stars attacks(hot_one({}), 3) end for name in N do assert(not string.find(name, "CRIME"), name) end end
-- the small stuff works on everyone
function C.small_stuff_every_frame() run(2) local n = got("agitation") assert(n >= 59 and n <= 61, n) end
function C.small_stuff_mission() W.mission = true run(5) eq(got("agitation"), 0, "frames") end
function C.small_stuff_unknown() W.mission = nil run(5) eq(got("agitation"), 0, "frames") end
function C.small_stuff_old_vise() vise.story = nil run(5) eq(got("agitation"), 0, "frames") end
function C.small_stuff_story_person() person({ pop = 7 }) run(5) eq(got("agitation"), 0, "frames") end
function C.small_stuff_partner() W.partner = person({ pop = 7 }) run(2) assert(got("agitation") > 50, "frames") end
function C.cutscene() W.cutscene = true calm_one(mad({})) run(5) eq(#W.calls, 0, "calls") end
-- missions: nothing at all is changed, not even once
local function busy_street() calm_one(mad({})) local a = hot_one({}) cop({ targets = me.h }) road({ x = 20 }) attacks(a, 5) end
function C.mission_from_the_start() W.mission = true busy_street() eq(#W.calls, 0, "calls") end
function C.mission_unknown() W.mission = nil busy_street() eq(#W.calls, 0, "calls") end
function C.mission_old_vise() vise.story = nil busy_street() eq(#W.calls, 0, "calls") end
function C.mission_error() vise.story.is_mission_active = function() error("no") end busy_street() eq(#W.calls, 0, "calls") end
function C.cutscene_busy() W.cutscene = true busy_street() eq(#W.calls, 0, "calls") end
function C.mission_begins_and_ends()
	busy_street() assert(#W.calls > 0, "before") W.mission = true W.calls = {} busy_street() eq(#W.calls, 0, "in the mission")
	W.mission = false run(2.5) eq(#W.calls, 0, "right after") for h, e in W.e do if e ~= me then W.e[h] = nil end end
	run(60) local p = calm_one(mad({})) local d = road({ x = 20 }) run(2) eq(got("remove", p), 1, "people") eq(got("ability", d), 1, "drivers") assert(got("agitation") > 0, "small stuff")
	local a = hot_one({}) local c = cop() attacks(a, 2) eq(got("arrest", c, a), 1, "police")
end
function C.mission_then_cutscene() W.mission = true run(5) W.mission = false W.cutscene = true run(5) W.mission = true W.cutscene = false run(5) W.mission = false busy_street() for _, x in W.calls do assert(x.t > 18, x.name .. " too early") end end
function C.mission_fight_is_not_carried_over() local a = hot_one({}) local c = cop({ blind = true }) attacks(a, 2) W.mission = true run(1) W.mission = false a.fights = {} c.blind = nil run(40) eq(got("arrest"), 0, "arrest") end
function C.angry_from_the_mission() W.mission = true local p = calm_one(mad({})) run(5) W.mission = false run(30) eq(got("remove", p), 0, "times") end
function C.angry_from_a_cutscene() W.cutscene = true local p = calm_one(mad({})) run(5) W.cutscene = false run(30) eq(got("remove", p), 0, "times") end
function C.mission_log() W.mission = true run(5) W.mission = false run(5) eq(#W.log, 3, "lines") end
function C.opt_mission_gives_back_once() fast() local d, c = road({ x = 60, speed = 20 }) run(2) W.mission = true run(10) eq(got("style", d, 0x104087), 1, "given back") eq(got("style", d), 2, "nothing more") W.mission = false run(5) eq(got("style", d, 262315), 2, "and kept again") end
function C.opt_mission_takes_the_driver() fast() local d = road({ x = 60, speed = 20 }) run(2) d.pop = 7 W.mission = true run(10) eq(got("style", d), 1, "left alone") end
-- driving
function C.partner_drives_another_car() local d = road({ x = 20 }) W.partner = d run(5) eq(got("ability", d), 0, "ability") end
local function untouched(d, what) for _, n in { "ability", "aggressive", "style" } do eq(got(n, d), 0, what .. " " .. n) end end
function C.riders_left_alone() local a, b, c = road({ x = 20, model = "0xB1" }), road({ x = 25, model = "0xB2" }), road({ x = 30 }) run(5) untouched(a, "motorbike") untouched(b, "bicycle") eq(got("ability", c), 1, "the car between them") eq(got("aggressive", c), 1, "the car between them") end
function C.opt_riders_left_alone() fast() local a, b, c = road({ x = 60, speed = 20, model = "0xB1" }), road({ x = 60, y = 3, speed = 10, model = "0xB2" }), road({ x = 70, speed = 20 }) run(5) untouched(a, "motorbike") untouched(b, "bicycle") eq(got("style", c, 262315), 1, "the car") end
function C.bike_unknown() for _, n in { "ENTITY::GET_ENTITY_MODEL", "VEHICLE::IS_THIS_MODEL_A_BIKE", "VEHICLE::IS_THIS_MODEL_A_BICYCLE" } do W.fail = { [n] = true } local d, c = road({ x = 20 }) run(3) untouched(d, n) W.fail = {} run(1) eq(got("ability", d), 1, "once it is known") W.e[d.h] = nil W.e[c.h] = nil end W.log = {} end
function C.rider_takes_a_car() local d, b = road({ x = 20, model = "0xB2" }) run(3) b.driver = nil d.car = vehicle({ x = 22, driver = d }) run(3) eq(got("ability", d), 1, "ability") eq(got("aggressive", d), 1, "aggressive") end
function C.driver_numbers_as_before() for i = 1, 20 do road({ x = 2 * i }) end run(3) eq(got("ability"), 20, "drivers") for _, x in W.calls do if x.name == "ability" then eq(x[2], 1, "ability") elseif x.name == "aggressive" then eq(x[2], number(x[1]) / 400, "aggressive") end end end
function C.crashed_into_a_rider() for _, m in { "0xB1", "0xB2" } do local mine = vehicle({ driver = me }) me.car = mine run(40) local d = calm_one({ foot = false }) local c = vehicle({ x = 6, driver = d, model = m }) d.car = c hurts(mine, c) run(1) c.driver = nil d.car = nil d.foot = true d.fights[me.h] = true run(60) eq(got("remove", d), 0, m .. " calmed") W.e[d.h] = nil end end
function C.lanes_off() fast() road({ x = 60, speed = 20 }) run(5) eq(got("style"), 0, "lanes") end
function C.opt_lane_kept_and_given_back() fast() local d, c = road({ x = 60, y = 3, speed = 20 }) run(3) eq(got("style", d, 262315), 1, "kept") eq(got("style", d, 0x104087), 0, "too early") c.x = -40 run(5) eq(got("style", d, 0x104087), 1, "given back") end
function C.opt_lane_when_you_slow_down() local car = fast() local d = road({ x = 60, speed = 20 }) run(2) car.speed = 5 run(0.6) eq(got("style", d, 0x104087), 1, "given back") end
function C.opt_lane_passenger() local car = fast() car.driver = person({ foot = false }) road({ x = 60, speed = 20 }) run(5) eq(got("style"), 0, "lanes") end
function C.opt_lane_not_for() fast() road({ x = 60, fx = -1, speed = 20 }) road({ x = 60, y = 9, speed = 20 }) road({ x = -10, speed = 20 }) road({ x = 60, speed = 50 }) road({ x = 60, speed = 20, class = 18 }) local d = road({ x = 60, speed = 20 }) d.pop = 7 local k = road({ x = 60, speed = 20 }) k.cop = true W.partner = road({ x = 60, speed = 20 }) run(5) eq(got("style"), 0, "lanes") end
function C.opt_twelve_at_most() fast() for i = 1, 20 do road({ x = 20 + 4 * i, speed = 20 }) end run(1.4) eq(got("style"), 12, "lanes") end
function C.opt_driver_joins_a_mission() fast() local d, c = road({ x = 60, speed = 20 }) run(2) d.pop = 7 c.x = -40 run(5) eq(got("style", d), 1, "left alone") end
function C.opt_driver_left_the_car() fast() local d, c = road({ x = 60, speed = 20 }) run(2) c.driver = nil run(5) eq(got("style", d), 1, "left alone") end
function C.opt_gone_driver() fast() local d, c = road({ x = 60, speed = 20 }) run(2) W.e[d.h] = nil W.e[c.h] = nil run(5) eq(got("style", d), 1, "left alone") end
function C.opt_cutscene_gives_back() fast() local d = road({ x = 60, speed = 20 }) run(2) W.cutscene = true run(0.1) eq(got("style", d, 0x104087), 1, "given back") end
function C.opt_unload_gives_back() fast() local d = road({ x = 60, speed = 20 }) run(2) W.unload("reload") eq(got("style", d, 0x104087), 1, "given back") end
function C.opt_shutdown_is_silent() fast() road({ x = 60, speed = 20 }) run(2) local n = #W.calls W.unload("shutdown") eq(#W.calls, n, "calls") end
function C.opt_stop_gives_back() fast() local d = road({ x = 60, speed = 20 }) run(2) W.broken = true vise.memory.read = function() error("broken") end run(3) eq(got("style", d, 0x104087), 1, "given back") local n = W.n run(5) eq(W.n, n, "still busy") W.log = {} end
function C.opt_no_sets_left_behind() fast() road({ x = 60, speed = 20 }) run(20) eq(next(W.sets), nil, "sets") end
-- handles and memory
function C.gone_handles() local p = calm_one(mad({})) W.ghosts = { string.pack("<I4I4I4I4", 5, 6, 7, 8), vehicle({}).h } run(3) eq(got("remove", p), 1, "times") end
function C.handle_used_again() local p = hot_one({ model = "0x01" }) local c = cop() hurts(me, p) run(1) p.model = "0x02" p.hits = nil run(35) attacks(p, 1) eq(got("arrest", c, p), 1, "arrest") end
function C.bad_array()
	local p = calm_one(mad({}))
	for _, at in { 12, 0x90000, 0x50004 } do W.garbage = at run(2) end
	W.garbage = nil
	for _, f in { function(b) buffer.writeu32(b, 8, 0xFFFFFFFF) end, function(b) buffer.writeu32(b, 8, 33) end, function(b) buffer.writeu32(b, 12, 5000) end, function(b) buffer.writeu32(b, 16, 8) end, function(b) buffer.writeu32(b, 8, 30) end } do W.spoil = f run(2) end
	eq(got("remove"), 0, "times") eq(got("agitation"), 0, "small stuff") W.spoil = nil run(2) eq(got("remove", p), 1, "times")
end
-- a long time, slow frames, trouble
function C.officers_are_forgotten() local seen for i = 1, 60 do local p = hot_one({}) local c = cop({ targets = me.h, blind = true }) attacks(p, 1) W.e[p.h] = nil W.e[c.h] = nil end run(400) local n = 0 for _, t in debugtables() do for _ in t do n += 1 end end eq(n, 0, "left in the tables") end
function C.slow_frames() local p = calm_one(mad({})) local d = road({ x = 20 }) for _ = 1, 20 do W.t += 1 W.tick(1) end assert(got("remove", p) >= 1, "people") eq(got("ability", d), 1, "cars") end
function C.errors_far_apart() local real = vise.memory.read for _ = 1, 5 do vise.memory.read = function() vise.memory.read = real error("hiccup") end run(90) end local p = calm_one(mad({})) run(2) eq(got("remove", p), 1, "times") W.log = {} end
function C.log_is_short() run(1300) eq(#W.log, 7, "lines") print(W.log[2]) print(W.log[3]) print(W.log[4]) end
function C.log_counts_reasons() local mine = vehicle({ driver = me }) me.car = mine run(40) local c = vehicle({ x = 6 }) hurts(mine, c) run(85) local pc, cars, dead = string.match(W.log[3], "reason (%d+)%% .- hit: (%d+), .- killed: (%d+)") pc, cars = tonumber(pc), tonumber(cars) assert(pc > 40 and pc < 60, W.log[3]) assert(cars >= 2 and cars <= 4, W.log[3]) eq(dead, "0", "killed") end
function C.load() for i = 1, 26 do hot_one(mad({})) end for i = 1, 6 do cop({ x = 9 + i }) end for i = 1, 48 do road({ x = i }) end local worst, sum, n = 0, 0, 0 for i = 1, 600 do W.t += 1 / 60 local before = W.n or 0 local t = os.clock() W.tick(1 / 60) local ms = (os.clock() - t) * 1000 sum += ms worst = math.max(worst, ms) n = math.max(n, W.n - before) end print(string.format("load: 32 people and 48 cars: at most %d natives in a frame; script and made-up street %.2f ms at worst, %.3f on average", n, worst, sum / 600)) assert(n < 1100, n) end
function C.each_native_can_fail()
	for name in N do
		W.fail = { [name] = true } W.calls = {} W.failing = name
		local p = calm_one(mad({})) local a = hot_one({}) local c = cop({ targets = me.h, blind = true }) road({ x = 60, speed = 20 }) attacks(a, 2)
		W.e[p.h] = nil W.e[a.h] = nil W.e[c.h] = nil run(1)
	end
	W.fail = {}
	for _, s in W.log do assert(string.find(s, "goes on without") or string.find(s, "running") or string.find(s, " min: ") or string.find(s, "kinds of people") or string.find(s, "you gave no reason") or string.find(s, "paused, can't tell") or string.find(s, "goes on$"), s) end
	run(60) local p = calm_one(mad({})) run(2) eq(got("remove", p), 1, "it stopped working")
end
-- Without an answer to these, nothing at all may be done about the person or the officer.
function C.no_answer_no_action()
	for _, name in { "ENTITY::_HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY_RECENTLY", "ENTITY::GET_ENTITY_POPULATION_TYPE", "PED::_IS_PED_A_COP", "PED::IS_PED_A_PLAYER", "PED::IS_PED_HUMAN", "PLAYER::_GET_PARTNER_PED", "PLAYER::GET_PLAYER_WANTED_LEVEL", "PED::IS_PED_IN_COMBAT", "ENTITY::DOES_ENTITY_EXIST", "ENTITY::IS_ENTITY_A_PED", "ENTITY::IS_ENTITY_DEAD", "MISC::_GET_PAUSE_STATE_FLAGS", "ANIMSCENE::_IS_CUTSCENE_PLAYING" } do
		W.fail = { [name] = true } W.calls = {}
		local p, a = calm_one(mad({})), hot_one({}) local c = cop({ targets = me.h }) attacks(a, 3)
		for _, x in W.calls do assert(x.name == "ability" or x.name == "aggressive" or x.name == "agitation", name .. ": " .. x.name) end
		W.e[p.h] = nil W.e[a.h] = nil W.e[c.h] = nil W.fail = {} run(60)
	end
	for _, name in { "LAW::IS_LAW_INCIDENT_ACTIVE", "LAW::ARE_WITNESSES_ACTIVE", "WEAPON::IS_PED_ARMED", "PED::_IS_PED_TARGETTING_ENTITY", "PED::IS_PED_INCAPACITATED" } do
		W.fail = { [name] = true } W.calls = {}
		local a = hot_one({}) local c = cop({ targets = me.h }) attacks(a, 3) eq(got("remove", c), 0, name) W.e[a.h] = nil W.e[c.h] = nil W.fail = {} run(60)
	end
	W.log = {}
end
local f = C[CASE]
if CASE == "list" then for k in C do print(k) end return end
f()
if CASE ~= "each_native_can_fail" then for _, s in W.log do if string.find(s, "goes on without") or string.find(s, "[^m]%]?:%d+:") then error(s) end end end
print("ok " .. CASE)
