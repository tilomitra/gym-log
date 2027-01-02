import Foundation

struct Lift: Codable, Equatable {
    let id: String
    let name: String
    let muscle: String
    let cues: [String]
    var equipment: String {
        guard !cues.isEmpty else { return "Custom" }
        switch id {
        case "curl", "fly", "bench", "lateral", "hammer", "chestrow", "split": return "Dumbbell"
        case "rdl", "squat", "deadlift", "barbench", "bentrow", "overhead": return "Barbell"
        default: return "Machine"
        }
    }
    var weightHint: String {
        switch equipment {
        case "Dumbbell": return "Enter the weight of one dumbbell."
        case "Barbell": return "Include the bar and all plates."
        default: return "Tap a number to enter weight or reps."
        }
    }
    func matches(_ query: String) -> Bool {
        let terms = [name, equipment, muscle, group, id == "rdl" ? "RDL" : ""].joined(separator: " ").lowercased()
        return query.lowercased().split(whereSeparator: { $0.isWhitespace }).allSatisfy { terms.contains($0) }
    }

    init(_ id: String, _ name: String, _ muscle: String, _ cues: [String] = []) {
        self.id = id
        self.name = name
        self.muscle = muscle
        self.cues = cues
    }
}

let library: [Lift] = [
    Lift("chest","Chest press","Chest",["Line up the handles with mid-chest.","Press forward with your feet planted and your back supported.","Bend your elbows slowly to return."]),
    Lift("leg","Leg press","Legs",["Plant both feet about shoulder-width apart.","Push through your whole foot, keeping your knees slightly bent at the top.","Lower slowly without letting your hips lift."]),
    Lift("row","Seated row","Back",["Sit tall, brace your feet and reach for the handle.","Pull toward your lower ribs with your elbows close.","Extend your arms without rounding your back."]),
    Lift("ham","Leg curl","Hamstrings",["Align your knees with the pivot and position the pad above your heels.","Curl your heels under the seat, keeping your hips down.","Return slowly without locking your knees."]),
    Lift("shoulder","Shoulder press","Shoulders",["Start with the handles near shoulder height.","Keep your ribs down as you press overhead.","Lower with control to a comfortable depth."]),
    Lift("curl","Dumbbell curl","Biceps",["Sit tall with a weight in each hand and your palms facing forward.","Keep your upper arms still as you curl.","Lower slowly. Record the weight of one dumbbell."]),
    Lift("crunch","Ab crunch","Core",["Secure your feet and rest your chest against the pad.","Exhale and curl your ribs toward your hips.","Ease back to the start with control."]),
    Lift("lat","Lat pulldown","Back",["Secure your thighs and grip the bar just outside shoulder width.","Draw your elbows down and bring the bar toward your upper chest.","Let the bar rise slowly without swinging."]),
    Lift("incline","Incline press","Chest",["Adjust the seat so the handles start near your upper chest.","Press up and forward, keeping your back against the pad.","Return with your wrists stacked over your elbows."]),
    Lift("hip","Hip thrust","Glutes",["Support your upper back on the pad and center the belt over your hips.","Drive through your feet until your trunk is in line with your thighs.","Lower your hips without arching your back."]),
    Lift("dip","Triceps dip","Triceps",["Sit upright with your elbows pointing back.","Press the handles down while keeping your shoulders relaxed.","Bend your elbows slowly to return."]),
    Lift("fly","Dumbbell reverse fly","Rear delts",["Hinge at your hips with soft knees and a neutral spine.","Raise the weights out to the sides with a slight bend in your elbows.","Lower without swinging. Record one dumbbell’s weight."]),
    Lift("calf","Calf raise","Calves",["Set the pad just above your knees and support the balls of your feet.","Lift your heels and pause at the top.","Lower your heels slowly through a comfortable range."]),
    Lift("hack","Hack squat","Quads",["Set your shoulders under the pads and plant both feet on the platform.","Keep your back against the pad as you bend your knees in line with your toes.","Press through your whole foot to rise with control."]),
    Lift("rdl","Romanian deadlift","Hamstrings",["Stand tall with the bar against your thighs and a slight bend in your knees.","Push your hips back, keeping your spine neutral and the bar close to your legs.","Stop when you feel a stretch in your hamstrings. Drive your hips forward to stand tall."]),
    Lift("extension","Leg extension","Quads",["Line up your knees with the pivot and rest the roller just above your ankles.","Keep your hips on the seat as you straighten your knees.","Pause briefly, then lower the pad with control."]),
    Lift("bench","Dumbbell bench press","Chest",["Lie on a flat bench with your feet planted and the dumbbells beside your chest.","Keep your wrists over your elbows as you press the weights up.","Lower slowly to a comfortable depth. Record one dumbbell’s weight."]),
    Lift("lateral","Lateral raise","Shoulders",["Stand tall with a dumbbell at each side and a slight bend in your elbows.","Raise your arms out to the sides to about shoulder height.","Lower without swinging. Record one dumbbell’s weight."]),
    Lift("hammer","Hammer curl","Biceps",["Hold a dumbbell in each hand with your palms facing in.","Keep your elbows at your sides and curl the weights toward your shoulders.","Lower slowly without twisting your wrists. Record one dumbbell’s weight."]),
    Lift("squat","Back squat","Quads",["Rest the bar across your upper back, not your neck, and brace your trunk.","Sit down between your hips with your knees in line with your toes.","Drive through your whole foot to stand. Set the safety bars just below your lowest point."]),
    Lift("deadlift","Deadlift","Glutes",["Stand with the bar over the middle of your feet and grip it just outside your legs.","Brace, keep your spine neutral and push the floor away with the bar close to your legs.","Stand tall without leaning back, then lower the bar the same way."]),
    Lift("barbench","Barbell bench press","Chest",["Lie with your eyes under the bar, your feet planted and your shoulder blades pulled together.","Lower the bar to mid-chest with your wrists over your elbows.","Press up until your arms are straight. Use a spotter or safety bars for heavy sets."]),
    Lift("bentrow","Barbell row","Back",["Hinge at your hips with soft knees and a neutral spine, and let the bar hang.","Pull the bar toward your lower ribs, leading with your elbows.","Lower with control and keep your trunk still."]),
    Lift("chestrow","Chest-supported row","Back",["Lie face down on an incline bench with your feet on the floor and a dumbbell in each hand.","Pull your elbows back past your ribs without lifting your chest off the pad.","Lower until your arms are straight. Record one dumbbell’s weight."]),
    Lift("overhead","Barbell overhead press","Shoulders",["Hold the bar at your collarbones with your hands just outside your shoulders.","Squeeze your glutes and press straight up, moving your head back to let the bar pass.","Finish with the bar over your shoulders, then lower it with control."]),
    Lift("split","Dumbbell split squat","Quads",["Take a long step forward and rise onto the ball of your back foot, with a dumbbell in each hand.","Lower straight down until your back knee is just above the floor.","Push through your front foot to rise. Do all reps, then switch legs. Record one dumbbell’s weight."])
]

struct Entry: Codable, Equatable {
    var pounds: Double
    var reps: Int
}

struct Workout: Codable, Equatable {
    var name: String
    var lifts: [String]
    var started = Date()
    var ended: Date?
    var sets: [String:[Entry]] = [:]
    var position = 0
    var restUntil: Date?
    var restTarget: Int?
    var pausedRest: Int?
    var restLength: Int?
    // Set when the workout should be in Apple Health, and whether it got there.
    var healthID: String?
    var inHealth: Bool?
    var count: Int { sets.values.reduce(0) { $0 + $1.count } }
    var duration: Int { max(0,Int((ended ?? Date()).timeIntervalSince(started))) }
    var current: String { lifts.indices.contains(position) ? lifts[position] : "" }
    func entries(_ id: String) -> [Entry] { sets[id] ?? [] }
    func best(_ id: String) -> Double? { entries(id).map { $0.pounds }.max() }
}

struct Logbook: Codable, Equatable {
    var appearance = 0
    var kg = false
    var rest = 90
    var goal = 3
    var history: [Workout] = []
    var active: Workout?
    var custom: [Lift] = []
    var notes: [String:String] = [:]
    // Figure in the muscle map. Missing in older data, which means male.
    var female: Bool?
    // Save finished workouts to Apple Health. Missing means off.
    var health: Bool?
    // Deleted workouts that still have to be removed from Apple Health.
    var healthRemovals: [String]?
    var all: [Lift] { library + custom }
    func lift(_ id: String) -> Lift { all.first { $0.id == id } ?? Lift(id,id,"Other") }
    var unit: String { kg ? "kg" : "lb" }
    var scale: Double { kg ? 0.45359237 : 1 }
    func show(_ pounds: Double) -> String { number(pounds * scale) }
    func weight(_ pounds: Double) -> String { show(pounds) + " " + unit }
    func label(_ e: Entry) -> String { weight(e.pounds) + " × " + String(e.reps) }
    func previous(_ id: String) -> [Entry] {
        history.last { !$0.entries(id).isEmpty }?.entries(id) ?? []
    }
    func best(_ id: String) -> Double? { history.compactMap { $0.best(id) }.max() }
    func suggestion(_ id: String, _ index: Int) -> Entry {
        let last = previous(id)
        if last.indices.contains(index) { return last[index] }
        return active?.entries(id).last ?? last.last ?? Entry(pounds:0,reps:10)
    }
    func week(_ date: Date) -> [Date] {
        let cal = Calendar.current
        let day = cal.startOfDay(for:date)
        let offset = (cal.component(.weekday,from:day)+5)%7
        return (0..<7).compactMap { cal.date(byAdding:.day,value:$0-offset,to:day) }
    }
    func sessions(_ date: Date) -> Int {
        history.filter { Calendar.current.isDate($0.started,inSameDayAs:date) }.count
    }
    static let key = "gym-log.book.1"
    // Never drops a log it cannot read: the next save would replace it, so a copy is set aside first.
    static func load(from store: UserDefaults = .standard) -> Logbook {
        let data = store.data(forKey:key)
        let saved = data.flatMap { try? JSONDecoder().decode(Logbook.self,from:$0) }
        var kept = unread(in:store)
        if let data, saved == nil, !kept.contains(data) {
            kept.append(data)
            store.set(kept,forKey:unreadKey)
        }
        var book = saved ?? Logbook()
        // A later version may be able to read a copy again. Put it back before letting go of it.
        let readable = kept.compactMap { try? JSONDecoder().decode(Logbook.self,from:$0) }
        guard !readable.isEmpty else { return book }
        for old in readable.reversed() { book.restore(old) }
        guard let merged = try? JSONEncoder().encode(book) else { return book }
        store.set(merged,forKey:key)
        let rest = kept.filter { (try? JSONDecoder().decode(Logbook.self,from:$0)) == nil }
        if rest.isEmpty { store.removeObject(forKey:unreadKey) } else { store.set(rest,forKey:unreadKey) }
        return book
    }
    static let unreadKey = key + ".unread"
    static func unread(in store: UserDefaults = .standard) -> [Data] {
        store.array(forKey:unreadKey) as? [Data] ?? []
    }
    // True until the first save after a failed read.
    static func isUnreadable(in store: UserDefaults = .standard) -> Bool {
        guard let data = store.data(forKey:key) else { return false }
        return (try? JSONDecoder().decode(Logbook.self,from:data)) == nil
    }
    func save(to store: UserDefaults = .standard) {
        if let data = try? JSONEncoder().encode(self) {
            store.set(data,forKey:Self.key)
            #if os(iOS)
            UserDefaults(suiteName:Self.group)?.set(data,forKey:Self.key)
            #endif
        }
    }
    // A copy for the widgets, which cannot read the app's own defaults. The app never reads it back.
    static let group = "group.com.gymlog.carbon"
    static func shared() -> Logbook {
        guard let data = UserDefaults(suiteName:group)?.data(forKey:key) else { return Logbook() }
        return (try? JSONDecoder().decode(Logbook.self,from:data)) ?? Logbook()
    }
}

extension Logbook {
    // Adds an older log to this one. This log wins where both have a value.
    mutating func restore(_ old: Logbook) {
        // Both logs number their custom exercises from zero, so match them by name.
        var ids = [String:String]()
        for item in old.custom {
            if let same = custom.first(where:{ $0.name.lowercased() == item.name.lowercased() }) {
                ids[item.id] = same.id
            } else {
                let id = "custom" + String(custom.count)
                ids[item.id] = id
                custom.append(Lift(id,item.name,item.muscle,item.cues))
            }
        }
        func renamed(_ workout: Workout) -> Workout {
            var copy = workout
            copy.lifts = workout.lifts.map { ids[$0] ?? $0 }
            copy.sets = Dictionary(workout.sets.map { (ids[$0.key] ?? $0.key,$0.value) },uniquingKeysWith:{ $0 + $1 })
            return copy
        }
        let known = history
        history += old.history.map(renamed).filter { item in
            // The same workout can differ in whether it has reached Apple Health yet.
            !known.contains { $0 == item || ($0.healthID != nil && $0.healthID == item.healthID) }
        }
        history.sort { $0.started < $1.started }
        if active == nil { active = old.active.map(renamed) }
        for (id, note) in old.notes where (notes[ids[id] ?? id] ?? "").isEmpty { notes[ids[id] ?? id] = note }
        // Settings that were not changed since go back to what they were.
        let fresh = Logbook()
        if appearance == fresh.appearance { appearance = old.appearance }
        if kg == fresh.kg { kg = old.kg }
        if rest == fresh.rest { rest = old.rest }
        if goal == fresh.goal { goal = old.goal }
        if female == nil { female = old.female }
        if health == nil { health = old.health }
        let waiting = healthRemovals ?? []
        let removals = waiting + (old.healthRemovals ?? []).filter { !waiting.contains($0) }
        healthRemovals = removals.isEmpty ? nil : removals
    }
}

func setCount(_ count: Int) -> String {
    String(count) + (count == 1 ? " set" : " sets")
}
func number(_ value: Double) -> String {
    let scaled = Int((value * 100).rounded())
    let d = scaled % 100
    if d == 0 { return String(scaled / 100) }
    return String(scaled / 100) + "." + (d % 10 == 0 ? String(d / 10) : two(d))
}
func two(_ value: Int) -> String { (value < 10 ? "0" : "") + String(value) }
func clock(_ seconds: Int) -> String {
    let t = max(0,seconds)
    return (t >= 3600 ? String(t/3600) + ":" + two(t/60%60) : String(t/60)) + ":" + two(t%60)
}
func stamp(_ date: Date, year: Bool = false) -> String {
    let cal = Calendar.current
    let month = ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"][cal.component(.month,from:date)-1]
    return month + " " + String(cal.component(.day,from:date)) + (year ? ", " + String(cal.component(.year,from:date)) : "")
}

extension Workout {
    var volume: Double {
        sets.values.reduce(0.0) { total, rows in
            total + rows.reduce(0.0) { $0 + $1.pounds * Double($1.reps) }
        }
    }

    var resting: Bool { pausedRest != nil || restUntil != nil }
    func secondsLeft(at now: Date) -> Int {
        if let remaining = pausedRest { return remaining }
        return max(0, Int(ceil((restUntil ?? now).timeIntervalSince(now))))
    }
    mutating func startRest(_ seconds: Int, at now: Date) {
        restTarget = nil
        pausedRest = nil
        restLength = seconds > 0 ? seconds : nil
        restUntil = seconds > 0 ? now.addingTimeInterval(Double(seconds)) : nil
    }
    mutating func toggleRest(at now: Date) {
        let remaining = secondsLeft(at: now)
        guard remaining > 0 else { return }
        if pausedRest == nil {
            pausedRest = remaining
            restUntil = nil
        } else {
            restUntil = now.addingTimeInterval(Double(remaining))
            pausedRest = nil
        }
    }
    mutating func adjustRest(_ delta: Int, at now: Date) {
        let remaining = min(3600, max(0, secondsLeft(at: now) + delta))
        restLength = max(remaining, restLength ?? 0)
        if pausedRest != nil && remaining > 0 {
            pausedRest = remaining
        } else {
            pausedRest = nil
            restUntil = now.addingTimeInterval(Double(remaining))
        }
    }
    // Stay on the same lift for extra sets if all planned lifts are complete.
    var nextPosition: Int? {
        if entries(current).count < 3 { return position }
        return (Array(lifts.indices.dropFirst(position + 1)) + Array(lifts.indices.prefix(position)))
            .first { entries(lifts[$0]).count < 3 }
    }
    // The lift to do now, or after the current rest. Nil once every planned set is logged.
    var upNext: Int? {
        let index = resting ? restTarget ?? nextPosition : position
        return index.flatMap { lifts.indices.contains($0) ? $0 : nil }
    }
    // Edits to a finished workout. An exercise is there only while it has sets.
    mutating func add(_ entry: Entry, to key: String) {
        if entries(key).isEmpty {
            lifts.removeAll { $0 == key }
            lifts.append(key)
        }
        sets[key,default:[]].append(entry)
    }
    mutating func removeSet(_ key: String, _ index: Int) {
        guard entries(key).indices.contains(index) else { return }
        sets[key]?.remove(at:index)
        if entries(key).isEmpty {
            sets[key] = nil
            lifts.removeAll { $0 == key }
        }
    }
    func topSet(_ key: String) -> Entry? {
        entries(key).max { a,b in a.pounds == b.pounds ? a.reps < b.reps : a.pounds < b.pounds }
    }
}

extension Lift {
    var group: String {
        switch muscle {
        case "Glutes", "Calves", "Hamstrings", "Quads": return "Legs"
        case "Rear delts": return "Shoulders"
        case "Biceps", "Triceps": return "Arms"
        default: return muscle
        }
    }
}

extension Logbook {
    func weeklyHistory(_ date: Date) -> [Workout] {
        guard let start = week(date).first,
              let end = Calendar.current.date(byAdding:.day,value:7,to:start) else { return [] }
        return history.filter { $0.started >= start && $0.started < end }
    }
    func coverage(_ date: Date) -> [String:Int] {
        var counts = [String:Int]()
        for session in weeklyHistory(date) {
            for (key, rows) in session.sets {
                counts[lift(key).group, default:0] += rows.count
            }
        }
        return counts
    }
    func record(_ key: String) -> (Workout, Entry)? {
        guard let best = best(key), let session = history.last(where:{ $0.best(key) == best }),
              let entry = session.topSet(key) else { return nil }
        return (session,entry)
    }
    func previousBest(_ key: String, before index: Int) -> Double? {
        history.prefix(max(0,index)).compactMap { $0.best(key) }.max()
    }
    // Where a set added to a finished workout starts: the set before it, or else the nearest earlier workout.
    func extraSet(_ key: String, in index: Int) -> Entry {
        guard history.indices.contains(index) else { return Entry(pounds:0,reps:10) }
        let earlier = history.prefix(index).last { !$0.entries(key).isEmpty }?.entries(key).first
        return history[index].entries(key).last ?? earlier ?? previous(key).first ?? Entry(pounds:0,reps:10)
    }
    // Converted weights can differ by a fraction of the smallest displayed unit.
    func beatsRecord(_ pounds: Double, previous: Double) -> Bool {
        pounds > previous && show(pounds) != show(previous) && show(pounds - previous) != "0"
    }
    // Whether a set in the current workout beats the saved best and every earlier set of that workout.
    func isRecord(_ key: String, _ index: Int, in rows: [Entry]) -> Bool {
        guard rows.indices.contains(index), let saved = best(key) else { return false }
        let previous = max(saved,rows.prefix(index).map { $0.pounds }.max() ?? 0)
        return beatsRecord(rows[index].pounds,previous:previous)
    }
    // Records from the latest workout only, so the highlight clears once another workout is saved.
    var freshRecords: [String] { improvements(history.count-1) }
    func improvements(_ index: Int) -> [String] {
        guard history.indices.contains(index) else { return [] }
        let session = history[index]
        return session.lifts.filter { key in
            guard let last = previousBest(key,before:index), let best = session.best(key) else { return false }
            return beatsRecord(best,previous:last)
        }
    }
}

// What Apple Health still needs. Kept free of HealthKit so the tests cover it.
extension Logbook {
    var healthQueue: [Workout] {
        health == true ? history.filter { $0.healthID != nil && $0.inHealth != true } : []
    }
    // Only workouts finished while the setting is on go to Apple Health.
    mutating func finish(_ session: Workout) {
        var session = session
        if health == true { session.healthID = UUID().uuidString }
        history.append(session)
    }
    mutating func delete(_ index: Int) {
        guard history.indices.contains(index) else { return }
        // Even if it is not marked as saved, a save may be under way.
        if let key = history.remove(at:index).healthID { healthRemovals = (healthRemovals ?? []) + [key] }
    }
    mutating func healthSaved(_ key: String) {
        if let index = history.firstIndex(where:{ $0.healthID == key }) { history[index].inHealth = true }
    }
    mutating func healthRemoved(_ key: String) {
        healthRemovals?.removeAll { $0 == key }
        if healthRemovals?.isEmpty == true { healthRemovals = nil }
    }
}

func whole(_ value: Double) -> String {
    let digits = String(Int(value.rounded()))
    var result = ""
    for (i, digit) in digits.enumerated() {
        if i > 0 && (digits.count-i) % 3 == 0 { result += "," }
        result.append(digit)
    }
    return result
}

// MARK: Generated workouts

struct Planned: Equatable {
    var id: String
    // The place in the focus this fills. Nil for an exercise added by hand.
    var slot: Int?
    // Chosen by hand, so Shuffle leaves it alone.
    var mine = false
}
struct Plan: Equatable {
    var focus: String
    // Only used when the focus is Muscles.
    var muscles: [String] = []
    var items: [Planned] = []
    var turn = 0
    var lifts: [String] { items.map { $0.id } }
    var title: String {
        if focus == "Open" { return "Open workout" }
        if focus != "Muscles" { return focus }
        return muscles.count > 2 ? String(muscles.count) + " muscle groups" : muscles.joined(separator:" and ")
    }
}

let focuses = ["Full body","Upper","Lower","Push","Pull","Muscles","Open"]
let muscleGroups = ["Chest","Back","Shoulders","Arms","Legs","Core"]

// Each focus is a list of places to fill, big lifts first. Earlier exercises in a pool are
// offered first to someone who has done none of them, so machines come before the barbell.
private let presses = ["chest","incline","bench","barbench"]
private let rows = ["row","chestrow","bentrow"]
private let pulls = ["lat"] + rows
private let squats = ["leg","hack","split","squat"]
private let hinges = ["hip","rdl","deadlift"]
private let overheads = ["shoulder","overhead"]
private let curls = ["curl","hammer"]
private let places: [String:[[String]]] = [
    "Full body": [presses,squats,pulls,hinges,overheads + ["lateral"],curls + ["dip"],["crunch"],["ham","extension"],["calf"],pulls,presses],
    "Upper": [presses,rows,overheads,["lat"],presses,curls,["dip"],["lateral"],["fly"],rows,curls,presses],
    "Lower": [squats,hinges,["ham"],["extension"],["calf"],squats,hinges],
    "Push": [presses,overheads,presses,["lateral"],["dip"],presses,overheads],
    "Pull": [["lat"],rows,["fly"],curls,rows,curls,rows],
    "Chest": [presses,presses,presses,presses],
    "Back": [["lat"],rows,rows,rows],
    "Shoulders": [overheads,["lateral"],["fly"],overheads],
    "Arms": [curls,["dip"],curls],
    "Legs": [squats,hinges,["ham"],["extension"],["calf"],squats,hinges],
    "Core": [["crunch"]]
]
private let usual = ["Full body":7,"Upper":7,"Lower":5,"Push":5,"Pull":5]
private let parts: [(name: String, words: String, muscles: [String])] = [
    ("Push","push muscles",["Chest","Shoulders","Triceps"]),
    ("Pull","pull muscles",["Back","Biceps","Rear delts"]),
    ("Lower","legs",["Legs","Glutes","Hamstrings","Quads","Calves"])
]
private func slots(_ focus: String, _ muscles: [String]) -> [[String]] {
    guard focus == "Muscles" else { return places[focus] ?? [] }
    // One place from each group in turn, so every group gets its main lift first.
    let lists = muscles.map { places[$0] ?? [] }
    let longest = lists.map { $0.count }.max() ?? 0
    var result = [[String]]()
    for i in 0..<longest {
        for list in lists where i < list.count { result.append(list[i]) }
    }
    return result
}
func planSize(_ muscles: [String]) -> Int {
    min(7,max(4,muscles.count*2),slots("Muscles",muscles).count)
}

extension Logbook {
    func lastDone(_ id: String) -> Date? { history.last { !$0.entries(id).isEmpty }?.started }

    // The exercise in the pool that was done longest ago. Later turns move down the list.
    private func choose(_ pool: [String], _ used: [String], _ turn: Int) -> String? {
        var free = pool.filter { !used.contains($0) }
        // Two barbell lifts are enough setup for one workout when something else fits.
        if used.filter({ lift($0).equipment == "Barbell" }).count >= 2 {
            let lighter = free.filter { lift($0).equipment != "Barbell" }
            if !lighter.isEmpty { free = lighter }
        }
        guard !free.isEmpty else { return nil }
        let dates: [Date] = free.map { lastDone($0) ?? Date.distantPast }
        let order: [Int] = free.indices.sorted { a, b in
            dates[a] == dates[b] ? a < b : dates[a] < dates[b]
        }
        return free[order[turn % order.count]]
    }
    private func fill(_ slots: [[String]], _ count: Int, _ turn: Int, keeping mine: [Planned]) -> [Planned] {
        var items = [Planned]()
        var used = mine.map { $0.id }
        var waiting = mine
        for (slot, pool) in slots.enumerated() {
            if let i = waiting.firstIndex(where:{ $0.slot == slot }) {
                items.append(waiting.remove(at:i))
            } else if items.count + waiting.count < count, let id = choose(pool,used,turn) {
                used.append(id)
                items.append(Planned(id:id,slot:slot))
            }
        }
        return items + waiting
    }
    func plan(_ focus: String, muscles: [String] = []) -> Plan {
        let ordered = muscleGroups.filter { muscles.contains($0) }
        let count = focus == "Muscles" ? planSize(ordered) : usual[focus] ?? 0
        var items = fill(slots(focus,ordered),count,0,keeping:[])
        if focus == "Muscles" {
            // Groups take turns above, so bring the big lifts back to the front and leave core for last.
            let big = Set(presses + pulls + squats + hinges + overheads)
            let main = items.filter { big.contains($0.id) }
            let core = items.filter { $0.id == "crunch" }
            let small = items.filter { !big.contains($0.id) && $0.id != "crunch" }
            items = main + small + core
        }
        return Plan(focus:focus,muscles:ordered,items:items)
    }
    // Nil when every exercise that fits is already in the workout.
    func shuffled(_ plan: Plan) -> Plan? {
        for turn in (plan.turn+1)...(plan.turn+12) {
            let items = fill(slots(plan.focus,plan.muscles),plan.items.count,turn,keeping:plan.items.filter { $0.mine })
            if Set(items.map { $0.id }) != Set(plan.lifts) {
                return Plan(focus:plan.focus,muscles:plan.muscles,items:items,turn:turn)
            }
        }
        return nil
    }
    func longer(_ plan: Plan) -> Plan? {
        for (slot, pool) in slots(plan.focus,plan.muscles).enumerated() where !plan.items.contains(where:{ $0.slot == slot }) {
            if let id = choose(pool,plan.lifts,plan.turn) {
                var next = plan
                next.items.append(Planned(id:id,slot:slot))
                return next
            }
        }
        return nil
    }
    // Drops a repeated muscle group first, so every group stays covered as long as possible.
    func shorter(_ plan: Plan) -> Plan? {
        guard plan.items.count > 2 else { return nil }
        let groups = plan.lifts.map { lift($0).group }
        let spare = plan.items.indices.filter { i in groups.filter { $0 == groups[i] }.count > 1 }
        var next = plan
        let drop = spare.last { !plan.items[$0].mine } ?? plan.items.lastIndex { !$0.mine } ?? plan.items.count-1
        next.items.remove(at:drop)
        return next
    }
    // Exercises for this focus that are not in the workout yet, main lifts first.
    func fitting(_ plan: Plan) -> [String] {
        var seen = Set(plan.lifts)
        return slots(plan.focus,plan.muscles).flatMap { $0 }.filter { seen.insert($0).inserted }
    }
    // Three sets each, with about 38 seconds of work per set.
    func minutes(_ count: Int) -> Int {
        let seconds = Double(count * 3 * (rest + 38))
        let fives = Int((seconds / 300).rounded())
        return max(5,fives * 5)
    }

    private func lastTrained(_ muscles: [String]) -> Date {
        let session = history.last { session in
            session.sets.contains { !$0.value.isEmpty && muscles.contains(lift($0.key).muscle) }
        }
        return session.map { Calendar.current.startOfDay(for:$0.started) } ?? .distantPast
    }
    // The part of the body rested longest. Equal rest everywhere means full body.
    var suggestedFocus: String {
        let days = parts.map { lastTrained($0.muscles) }
        let oldest = days.min() ?? .distantPast
        if days.allSatisfy({ $0 == oldest }) { return "Full body" }
        if days[0] == oldest && days[1] == oldest { return "Upper" }
        return parts[days.firstIndex(of:oldest) ?? 0].name
    }
    var suggestedPlan: Plan { plan(suggestedFocus) }
    func status(_ focus: String, _ now: Date) -> String {
        let names = focus == "Full body" ? ["Push","Pull","Lower"] : focus == "Upper" ? ["Push","Pull"] : [focus]
        let trained: [(words: String, day: Date)] = parts.filter { names.contains($0.name) }
            .map { (words:$0.words,day:lastTrained($0.muscles)) }
        guard let latest = trained.map({ $0.day }).max(), latest > .distantPast else {
            return focus == "Full body" ? "Every muscle group in one workout." : "Not trained yet."
        }
        let cal = Calendar.current
        let days = max(0,cal.dateComponents([.day],from:latest,to:cal.startOfDay(for:now)).day ?? 0)
        let ago = days == 0 ? "today" : days == 1 ? "yesterday" : String(days) + " days ago"
        let recent = trained.filter { $0.day == latest }
        if recent.count == trained.count { return "Last trained " + ago + "." }
        return "You trained " + recent.map { $0.words }.joined(separator:" and ") + " " + ago + "."
    }
}

// MARK: Stretching

struct Stretch: Equatable {
    // Names the media files. The video shows the right side, and the app mirrors it for the left.
    let id: String
    let name: String
    let side: String
    let area: String
    let cue: String
}

// A guided routine without sets or weights, so it is never part of the log.
struct StretchSession: Equatable {
    // Seconds for each hold, including a few to move into position. Fifteen holds make ten minutes.
    static let hold = 40
    static let steps: [Stretch] = [
        each("stretchfold","Chest-opening fold","Chest and hamstrings","Clasp your hands behind your back. Fold forward from your hips with soft knees and let your arms float up."),
        sides("stretchquad","Standing quad stretch","Quads","Hold your foot behind you with your knees together. Tuck your hips under. Touch a wall for balance."),
        each("stretchsquat","Deep squat hold","Hips and ankles","Sit low with your feet wide and your heels down. Press your knees out gently with your elbows."),
        sides("stretchhip","Kneeling hip flexor stretch","Front of the hip, side of the body","Kneel with the other foot in front. Squeeze your glute, shift forward and reach up with the arm on the kneeling side."),
        each("stretchdog","Downward dog","Calves, hamstrings and shoulders","From hands and knees, lift your hips up and back. Press your chest toward your thighs and bend one knee, then the other."),
        each("stretchcat","Cat-cow","Spine","On hands and knees, round your back as you breathe out. Let your belly drop as you breathe in."),
        sides("stretchthread","Thread the needle","Upper back and shoulders","On hands and knees, slide this arm under your chest, palm up. Rest your shoulder and head on the floor."),
        each("stretchbutterfly","Butterfly stretch","Inner thighs","Sit tall with the soles of your feet together. Let your knees drop and lean forward from your hips."),
        each("stretchwide","Wide-leg forward fold","Inner thighs and hamstrings","Sit with your legs wide and your toes up. Walk your hands forward with a long back."),
        sides("stretchfour","Figure four stretch","Glutes and outer hip","Lie on your back. Cross this ankle over the other knee and pull that thigh toward your chest."),
        each("stretchchild","Child’s pose","Back, hips and shoulders","Kneel with your knees wide and sit back on your heels. Reach your arms forward and breathe slowly.")
    ].flatMap { $0 }
    static let length = steps.count * hold
    static let media = steps.filter { $0.side != "Left side" }.map { $0.id }
    private static func each(_ id: String, _ name: String, _ area: String, _ cue: String) -> [Stretch] {
        [Stretch(id:id,name:name,side:"",area:area,cue:cue)]
    }
    private static func sides(_ id: String, _ name: String, _ area: String, _ cue: String) -> [Stretch] {
        ["Left side","Right side"].map { Stretch(id:id,name:name,side:$0,area:area,cue:cue) }
    }

    // Seconds done before the clock last started. The clock is paused while `since` is nil.
    var done = 0
    var since: Date?

    func seconds(at now: Date) -> Int {
        // A timer tick can land a hair before the whole second.
        let run = since.map { max(0,Int(now.timeIntervalSince($0) + 0.05)) } ?? 0
        return min(Self.length,done + run)
    }
    func secondsLeft(at now: Date) -> Int { Self.length - seconds(at:now) }
    // Nil once every hold is done.
    func step(at now: Date) -> Int? {
        let index = seconds(at:now) / Self.hold
        return index < Self.steps.count ? index : nil
    }
    func holdLeft(at now: Date) -> Int {
        step(at:now) == nil ? 0 : Self.hold - seconds(at:now) % Self.hold
    }
    mutating func pause(at now: Date) {
        done = seconds(at:now)
        since = nil
    }
    mutating func toggle(at now: Date) {
        if since == nil { since = now } else { pause(at:now) }
    }
    mutating func skip(at now: Date) { move(to:(seconds(at:now) / Self.hold + 1) * Self.hold,at:now) }
    // Starts this hold again, or goes to the one before during the first seconds.
    mutating func back(at now: Date) {
        let current = seconds(at:now)
        move(to:((current - 3) / Self.hold) * Self.hold,at:now)
    }
    private mutating func move(to second: Int, at now: Date) {
        done = min(Self.length,max(0,second))
        if since != nil { since = now }
    }
}
