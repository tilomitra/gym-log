import Foundation

let now = Date(timeIntervalSince1970: 1752000000)
var log = Logbook()
let light = Entry(pounds:90,reps:10)
let heavy = Entry(pounds:95,reps:8)
var session = Workout(name:"Full Body A",lifts:["chest","leg","curl"],started:now)
session.sets["chest"] = [light,light]
precondition(session.nextPosition == 0)
session.sets["chest"]?.append(light)
precondition(session.nextPosition == 1)
session.sets["leg"] = Array(repeating:heavy,count:3)
session.sets["curl"] = [light,light,light]
precondition(session.nextPosition == nil)
precondition(session.volume == 7680)
session.startRest(90,at:now)
session.toggleRest(at:now.addingTimeInterval(10))
session.adjustRest(-15,at:now.addingTimeInterval(60))
precondition(session.secondsLeft(at:now.addingTimeInterval(100)) == 65)
session.restTarget = 2
log.active = session
let saved = try JSONEncoder().encode(log)
var resumed = try JSONDecoder().decode(Logbook.self,from:saved)
precondition(resumed.active == session)
resumed.active?.toggleRest(at:now.addingTimeInterval(120))
precondition(resumed.active?.secondsLeft(at:now.addingTimeInterval(180)) == 5)
// Data written by the earlier release has no pause or next-lift fields.
var legacy = try JSONSerialization.jsonObject(with:saved) as! [String:Any]
var existing = legacy["active"] as! [String:Any]
for key in ["restLength","restTarget","pausedRest"] { existing.removeValue(forKey:key) }
legacy["active"] = existing
let old = try JSONDecoder().decode(Logbook.self,from:JSONSerialization.data(withJSONObject:legacy))
precondition(old.active?.sets == session.sets && old.active?.restTarget == nil)
precondition(old.female == nil)
// A log that cannot be read is kept through later saves, and comes back once it can be read.
let suite = "gym-log.tests"
let store = UserDefaults(suiteName:suite)!
store.removePersistentDomain(forName:suite)
precondition(Logbook.load(from:store) == Logbook() && !Logbook.isUnreadable(in:store))
var earlier = Logbook()
earlier.kg = true
earlier.goal = 5
earlier.custom = [Lift("custom0","Farmer carry","Other"),Lift("custom1","Sled push","Other")]
earlier.notes = ["custom0":"Two lengths","chest":"Seat 4"]
var carry = Workout(name:"Open",lifts:["custom0","chest"],started:now)
carry.sets = ["custom0":[heavy],"chest":[light]]
earlier.history = [carry]
earlier.active = session
let readable = try JSONEncoder().encode(earlier)
let broken = Data("{\"history\":7}".utf8)
store.set(broken,forKey:Logbook.key)
precondition(Logbook.isUnreadable(in:store))
var newer = Logbook.load(from:store)
precondition(newer == Logbook() && Logbook.unread(in:store) == [broken])
_ = Logbook.load(from:store)
precondition(Logbook.unread(in:store) == [broken])
newer.goal = 4
newer.custom = [Lift("custom0","sled push","Other")]
newer.notes = ["chest":"Seat 5"]
var push = Workout(name:"Open",lifts:["custom0"],started:now.addingTimeInterval(86400))
push.sets = ["custom0":[light]]
newer.history = [push]
newer.save(to:store)
precondition(!Logbook.isUnreadable(in:store))
precondition(Logbook.load(from:store) == newer && Logbook.unread(in:store) == [broken])
// Stands in for a version that can read the copy. The other copy stays.
store.set([broken,readable],forKey:Logbook.unreadKey)
let joined = Logbook.load(from:store)
precondition(Logbook.unread(in:store) == [broken])
precondition(joined.custom.map { $0.id } == ["custom0","custom1"] && joined.custom[1].name == "Farmer carry")
precondition(joined.history.count == 2 && joined.history[1] == push)
precondition(joined.history[0].lifts == ["custom1","chest"])
precondition(joined.history[0].sets == ["custom1":[heavy],"chest":[light]])
precondition(joined.notes == ["custom1":"Two lengths","chest":"Seat 5"])
precondition(joined.kg && joined.goal == 4 && joined.active == session)
precondition(Logbook.load(from:store) == joined)
// Restoring the same copy twice adds nothing.
var again = joined
again.restore(earlier)
precondition(again == joined)
store.removePersistentDomain(forName:suite)
var figure = Logbook()
figure.female = true
let reopened = try JSONDecoder().decode(Logbook.self,from:JSONEncoder().encode(figure))
precondition(reopened.female == true)
session.startRest(0,at:now)
precondition(!session.resting && session.restTarget == nil)
session.ended = now.addingTimeInterval(2400)
log.active = nil
log.history.append(session)
precondition(log.improvements(0).isEmpty)
precondition(log.suggestion("chest",1) == light)
session.sets = ["chest":[heavy]]
log.history.append(session)
precondition(log.improvements(1) == ["chest"])
precondition(log.record("chest")?.1 == heavy)
precondition(log.coverage(now) == ["Chest":4,"Legs":3,"Arms":3])
precondition(log.coverage(now.addingTimeInterval(86400*9)).isEmpty)
log.kg = true
precondition(log.weight(90) == "40.82 kg")
log.history.removeLast()
precondition(log.best("chest") == 90)
precondition(log.week(now).count == 7)

// Re-entering a converted weight to two decimals must not award a "+0" record.
var mixed = Logbook()
var baseline = Workout(name:"Open",lifts:["chest"])
baseline.sets["chest"] = [Entry(pounds:100,reps:8)]
mixed.history.append(baseline)
mixed.kg = true
let equivalent = Double(mixed.show(100))! / mixed.scale
baseline.sets["chest"] = [Entry(pounds:equivalent,reps:10)]
mixed.history.append(baseline)
precondition(mixed.improvements(1).isEmpty)
baseline.sets["chest"] = [Entry(pounds:equivalent+2.5/mixed.scale,reps:10)]
mixed.history.append(baseline)
precondition(mixed.improvements(2) == ["chest"])
precondition(Set(library.map { $0.id }).count == library.count)
let additions = ["hack","rdl","extension","bench","lateral","hammer"]
var expandedBook = Logbook()
func results(_ query: String) -> [String] {
    expandedBook.all.filter { $0.matches(query) }.map { $0.id }
}
precondition(results("  RDL ") == ["rdl"] && results("deadlift barbell") == ["rdl","deadlift"])
precondition(results("machine quads") == ["hack","extension"])
precondition(results("legs").contains("rdl"))
precondition(results("dumbbell") == ["curl","fly","bench","lateral","hammer","chestrow","split"])
precondition(results("barbell").count == 6 && library.allSatisfy { $0.cues.count == 3 })
precondition(results("   ").count == library.count)
var extraSession = Workout(name:"Open",lifts:additions,started:now)
for key in additions {
    precondition(expandedBook.lift(key).cues.count == 3)
    extraSession.sets[key] = [light]
}
extraSession.ended = now.addingTimeInterval(600)
expandedBook.history = [extraSession]
for key in additions { extraSession.sets[key] = [heavy] }
expandedBook.history.append(extraSession)
let decodedBook = try JSONDecoder().decode(Logbook.self,from:JSONEncoder().encode(expandedBook))
precondition(decodedBook.improvements(1) == additions)
precondition(decodedBook.coverage(now) == ["Legs":6,"Chest":2,"Shoulders":2,"Arms":2])
for key in additions {
    precondition(decodedBook.record(key)?.1 == heavy)
    precondition(decodedBook.suggestion(key,0) == heavy)
}
// A full routine should advance exactly once per three sets, including after a rest.
for focus in ["Full body","Upper"] {
    var full = Workout(name:focus,lifts:Logbook().plan(focus).lifts,started:now)
    for index in full.lifts.indices {
        precondition(full.position == index)
        let key = full.current
        for count in 1...3 {
            full.sets[key,default:[]].append(light)
            full.startRest(15,at:now)
            precondition(full.secondsLeft(at:now.addingTimeInterval(15)) == 0)
            full.startRest(0,at:now)
            if count < 3 { precondition(full.nextPosition == index) }
        }
        if let next = full.nextPosition { full.position = next }
    }
    precondition(full.count == 21 && full.nextPosition == nil)
    precondition(full.volume == 18900)
}
// A record highlights once, not for ties or repeats, and clears after the next workout.
var fresh = Logbook()
precondition(!fresh.isRecord("chest",0,in:[light]) && fresh.freshRecords.isEmpty)
var visit = Workout(name:"Open",lifts:["chest"],started:now)
visit.sets["chest"] = [light]
fresh.history.append(visit)
let climb = [light,heavy,heavy,Entry(pounds:100,reps:1)]
precondition(climb.indices.map { fresh.isRecord("chest",$0,in:climb) } == [false,true,false,true])
precondition(!fresh.isRecord("chest",-1,in:[]) && !fresh.isRecord("leg",0,in:[heavy]))
visit.sets["chest"] = climb
fresh.history.append(visit)
precondition(fresh.freshRecords == ["chest"])
fresh.history.append(visit)
precondition(fresh.freshRecords.isEmpty)
var open = Workout(name:"Open",lifts:["custom0"],started:now)
open.sets["custom0"] = [heavy]
open.ended = now.addingTimeInterval(90)
var customLog = Logbook()
customLog.custom = [Lift("custom0","Farmer carry","Other")]
customLog.notes["custom0"] = "Two lengths"
customLog.history = [open]
let restored = try JSONDecoder().decode(Logbook.self,from:JSONEncoder().encode(customLog))
precondition(restored == customLog && restored.coverage(now) == ["Other":1])
precondition(restored.record("custom0")?.1 == heavy)
// Widgets show the lift after the current rest.
var upcoming = Workout(name:"Full Body A",lifts:["chest","leg"],started:now)
precondition(upcoming.upNext == 0)
upcoming.sets["chest"] = [light,light,light]
precondition(upcoming.upNext == 0)
upcoming.startRest(90,at:now)
precondition(upcoming.upNext == 1)
upcoming.restTarget = 0
precondition(upcoming.upNext == 0)
upcoming.restTarget = nil
upcoming.sets["leg"] = [light,light,light]
precondition(upcoming.upNext == nil)
precondition(Workout(name:"Open",lifts:[]).upNext == nil)

// Generated workouts. Every focus fills its usual size without repeats, and only from its own muscles.
let blank = Logbook()
let sizes = ["Full body":7,"Upper":7,"Lower":5,"Push":5,"Pull":5,"Open":0]
let allowed = [
    "Push":["Chest","Shoulders","Triceps"], "Pull":["Back","Biceps","Rear delts"],
    "Lower":["Legs","Glutes","Hamstrings","Quads","Calves"]
]
for (focus, size) in sizes {
    var plan = blank.plan(focus)
    precondition(plan.items.count == size && Set(plan.lifts).count == size)
    precondition(blank.longer(blank.plan("Open")) == nil)
    // Growing to the limit uses each exercise once, then stops.
    while let next = blank.longer(plan) { plan = next }
    precondition(Set(plan.lifts).count == plan.items.count)
    precondition(plan.lifts.allSatisfy { library.map { $0.id }.contains($0) })
    if let muscles = allowed[focus] {
        precondition(plan.lifts.allSatisfy { muscles.contains(blank.lift($0).muscle) })
    }
    while let next = blank.shorter(plan) { plan = next }
    precondition(focus == "Open" || plan.items.count == 2)
}
// Someone new starts on machines, and no plan asks for more than two barbell lifts.
precondition(blank.plan("Push").lifts == ["chest","shoulder","incline","lateral","dip"])
precondition(blank.plan("Lower").lifts == ["leg","hip","ham","extension","calf"])
for focus in sizes.keys where focus != "Open" {
    var plan = blank.plan(focus)
    var seen = Set(plan.lifts)
    for _ in 0..<12 {
        guard let next = blank.shuffled(plan) else { break }
        precondition(Set(next.lifts) != Set(plan.lifts) && next.items.count == plan.items.count)
        precondition(next.lifts.filter { blank.lift($0).equipment == "Barbell" }.count <= 2)
        plan = next
        seen.formUnion(plan.lifts)
    }
    precondition(seen.count > sizes[focus]!)
}
// The exercise done longest ago comes first, and one never done comes before that.
func finished(_ name: String, _ lifts: [String], _ day: Double) -> Workout {
    var done = Workout(name:name,lifts:lifts,started:now.addingTimeInterval(86400*day))
    for key in lifts { done.sets[key] = [light,light,light] }
    return done
}
var varied = Logbook()
varied.history = [finished("Push",["bench","barbench"],0),finished("Push",["chest","incline"],3)]
precondition(varied.plan("Push").lifts.first == "bench")
varied.history.removeFirst()
precondition(varied.plan("Push").lifts.first == "bench" && varied.plan("Push").lifts.contains("barbench"))
// Shuffle and length changes keep an exercise chosen by hand in its place.
var picky = blank.plan("Push")
picky.items[1] = Planned(id:"overhead",slot:1,mine:true)
picky.items.append(Planned(id:"crunch",mine:true))
for _ in 0..<6 {
    picky = blank.shuffled(picky)!
    precondition(picky.lifts[1] == "overhead" && picky.lifts.last == "crunch" && picky.items.count == 6)
}
while let next = blank.shorter(picky) { picky = next }
precondition(picky.lifts == ["overhead","crunch"])
// Removing an exercise frees its place for a longer workout.
var gap = blank.plan("Pull")
gap.items.remove(at:0)
precondition(blank.longer(gap)?.items.last?.slot == 0)
// Picked muscles keep the screen's order, cover every group and leave core for last.
let mix = blank.plan("Muscles",muscles:["Core","Chest"])
precondition(mix.title == "Chest and Core" && mix.lifts == ["chest","incline","bench","crunch"])
precondition(planSize(["Core"]) == 1 && planSize(muscleGroups) == 7 && planSize([]) == 0)
let everything = blank.plan("Muscles",muscles:muscleGroups)
precondition(everything.title == "6 muscle groups" && everything.lifts.last == "crunch")
precondition(Set(everything.lifts.map { blank.lift($0).group }) == Set(muscleGroups))
precondition(blank.minutes(7) == 45 && blank.minutes(5) == 30)
// The suggestion follows the muscles rested longest, whatever the workouts were called.
precondition(blank.suggestedFocus == "Full body")
var split = Logbook()
split.history = [finished("Full Body A",["chest","hack","row"],0)]
precondition(split.suggestedFocus == "Full body")
split.history.append(finished("Lower",["leg"],1))
precondition(split.suggestedFocus == "Upper")
split.history.append(finished("Push",["chest"],2))
precondition(split.suggestedFocus == "Pull")
split.history.append(finished("Pull",["lat"],3))
precondition(split.suggestedFocus == "Lower")
let fourth = now.addingTimeInterval(86400*4)
precondition(split.status("Lower",fourth) == "Last trained 3 days ago.")
precondition(split.status("Upper",fourth) == "You trained pull muscles yesterday.")
precondition(blank.status("Pull",now) == "Not trained yet.")
// Editing a finished workout. Records and history follow the corrected sets.
var typo = Logbook()
typo.history = [finished("Lower",["leg"],0),finished("Lower",["leg","ham"],2)]
typo.history[1].sets["leg"]?[1].pounds = 900
precondition(typo.improvements(1) == ["leg"] && typo.best("leg") == 900)
typo.history[1].sets["leg"]?[1].pounds = 90
precondition(typo.improvements(1).isEmpty && typo.best("leg") == 90)
typo.history[1].removeSet("leg",3)
precondition(typo.history[1].count == 6)
typo.history[1].removeSet("leg",0)
precondition(typo.history[1].entries("leg").count == 2 && typo.history[1].lifts == ["leg","ham"])
typo.history[1].removeSet("leg",0)
typo.history[1].removeSet("leg",0)
precondition(typo.history[1].lifts == ["ham"] && typo.history[1].sets["leg"] == nil)
// An added set repeats the one before it, or starts from an earlier workout, never from a later one if it can help it.
typo.history[0].sets["leg"] = [heavy]
typo.history.append(finished("Lower",["leg","calf"],4))
precondition(typo.extraSet("leg",in:1) == heavy && typo.extraSet("calf",in:1) == light)
precondition(typo.extraSet("curl",in:1) == Entry(pounds:0,reps:10))
typo.history[1].add(heavy,to:"leg")
precondition(typo.history[1].lifts == ["ham","leg"] && typo.extraSet("leg",in:1) == heavy)
// A planned exercise that was skipped moves to the end when it gets its first set.
var skipped = Workout(name:"Push",lifts:["chest","dip"],started:now)
skipped.sets["dip"] = [light]
skipped.add(light,to:"chest")
precondition(skipped.lifts == ["dip","chest"] && skipped.count == 2)
// Apple Health gets only workouts finished while the setting is on, each once, and hears about deletions.
precondition(old.health == nil && old.healthRemovals == nil && old.healthQueue.isEmpty)
var synced = Logbook()
synced.finish(visit)
precondition(synced.history.count == 1 && synced.history[0].healthID == nil)
synced.health = true
precondition(synced.healthQueue.isEmpty)
synced.finish(visit)
synced.finish(visit)
let ids = synced.healthQueue.compactMap { $0.healthID }
precondition(ids.count == 2 && ids[0] != ids[1])
synced.healthSaved(ids[0])
precondition(synced.healthQueue.map { $0.healthID } == [ids[1]])
let kept = try JSONDecoder().decode(Logbook.self,from:JSONEncoder().encode(synced))
precondition(kept == synced)
// A restored log keeps the setting, what is waiting and what already arrived, without doubling a workout.
var before = synced
before.healthRemovals = ["gone"]
var regained = Logbook()
regained.restore(before)
precondition(regained.health == true && regained.healthRemovals == ["gone"])
precondition(regained.healthQueue.map { $0.healthID } == [ids[1]])
before.healthSaved(ids[1])
before.healthRemovals = ["gone","later"]
regained.restore(before)
precondition(regained.history.filter { $0.healthID == ids[1] }.count == 1)
precondition(regained.healthRemovals == ["gone","later"])
var refused = Logbook()
refused.health = false
refused.restore(before)
precondition(refused.health == false)
synced.health = false
precondition(synced.healthQueue.isEmpty)
synced.delete(0)
precondition(synced.healthRemovals == nil)
synced.delete(1)
synced.delete(0)
synced.delete(5)
precondition(synced.history.isEmpty && synced.healthRemovals == [ids[1],ids[0]])
// A save that ends after the deletion must not bring the workout back.
synced.healthSaved(ids[1])
precondition(synced.history.isEmpty)
synced.healthRemoved(ids[1])
precondition(synced.healthRemovals == [ids[0]])
synced.healthRemoved(ids[0])
precondition(synced.healthRemovals == nil)

// Stretching lasts ten minutes, pauses, and moves by whole holds.
precondition(StretchSession.length == 600)
precondition(StretchSession.steps.filter { $0.side == "Left side" }.count == StretchSession.steps.filter { $0.side == "Right side" }.count)
precondition(StretchSession.media.count == 11 && Set(StretchSession.media + library.map { $0.id }).count == 11 + library.count)
let mat = Date(timeIntervalSince1970:1_000)
var limber = StretchSession(since:mat)
precondition(limber.step(at:mat) == 0 && limber.holdLeft(at:mat) == 40 && limber.secondsLeft(at:mat) == 600)
precondition(limber.holdLeft(at:mat.addingTimeInterval(39)) == 1)
precondition(limber.step(at:mat.addingTimeInterval(39.99)) == 1)
limber.pause(at:mat.addingTimeInterval(50))
precondition(limber.step(at:mat.addingTimeInterval(500)) == 1 && limber.holdLeft(at:mat.addingTimeInterval(500)) == 30)
limber.back(at:mat)
precondition(limber.done == 40 && limber.since == nil)
limber.back(at:mat)
precondition(limber.done == 0)
limber.back(at:mat)
precondition(limber.done == 0)
limber.toggle(at:mat)
limber.skip(at:mat.addingTimeInterval(10))
precondition(limber.step(at:mat.addingTimeInterval(10)) == 1 && limber.holdLeft(at:mat.addingTimeInterval(15)) == 35)
precondition(limber.step(at:mat.addingTimeInterval(5_000)) == nil && limber.secondsLeft(at:mat.addingTimeInterval(5_000)) == 0)
limber.skip(at:mat.addingTimeInterval(5_000))
precondition(limber.done == 600 && limber.holdLeft(at:mat.addingTimeInterval(5_000)) == 0)
print("Workout, rest, progression and persistence checks passed")
