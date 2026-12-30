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
print("Workout, rest, progression and persistence checks passed")
