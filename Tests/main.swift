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
print("Workout, rest, progression and persistence checks passed")
