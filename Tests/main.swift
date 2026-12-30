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
// Adding library-only lifts must not reorder the existing routines.
precondition(Set(library.map { $0.id }).count == library.count)
precondition(plans.map { plan in plan.map { library[$0].id } } == [
    ["chest","hack","row","ham","shoulder","curl","crunch"],
    ["leg","lat","incline","hip","dip","fly","calf"], []
])
let additions = ["hack","rdl","extension","bench","lateral","hammer"]
var expandedBook = Logbook()
func results(_ query: String) -> [String] {
    expandedBook.all.filter { $0.matches(query) }.map { $0.id }
}
precondition(results("  RDL ") == ["rdl"] && results("deadlift barbell") == ["rdl"])
precondition(results("machine quads") == ["hack","extension"])
precondition(results("legs").contains("rdl"))
precondition(results("dumbbell") == ["curl","fly","bench","lateral","hammer"])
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
for (planIndex, indices) in plans.prefix(2).enumerated() {
    var full = Workout(name:routines[planIndex],lifts:indices.map { library[$0].id },started:now)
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
// Widgets show the lift after the current rest and alternate the two planned routines.
var upcoming = Workout(name:routines[0],lifts:["chest","leg"],started:now)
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
var rotation = Logbook()
precondition(rotation.nextRoutine == 0)
for (name, next) in [(routines[0],1),("Open",1),(routines[1],0),("Open",0)] {
    rotation.history.append(Workout(name:name,lifts:["chest"],started:now))
    precondition(rotation.nextRoutine == next)
}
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
print("Workout, rest, progression and persistence checks passed")
