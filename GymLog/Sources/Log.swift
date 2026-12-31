import Foundation

struct Lift: Codable, Equatable {
    let id: String
    let name: String
    let muscle: String
    let cues: [String]
    var equipment: String {
        guard !cues.isEmpty else { return "Custom" }
        switch id {
        case "curl", "fly", "bench", "lateral", "hammer": return "Dumbbell"
        case "rdl": return "Barbell"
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
    Lift("hammer","Hammer curl","Biceps",["Hold a dumbbell in each hand with your palms facing in.","Keep your elbows at your sides and curl the weights toward your shoulders.","Lower slowly without twisting your wrists. Record one dumbbell’s weight."])
]
let routines = ["Full Body A","Full Body B","Open"]
let plans = [[0,13,2,3,4,5,6],[1,7,8,9,10,11,12],[]]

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
        history += old.history.map(renamed).filter { !known.contains($0) }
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
    // The planned routine that was not done last.
    var nextRoutine: Int {
        history.last { $0.name == routines[0] || $0.name == routines[1] }?.name == routines[0] ? 1 : 0
    }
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

func whole(_ value: Double) -> String {
    let digits = String(Int(value.rounded()))
    var result = ""
    for (i, digit) in digits.enumerated() {
        if i > 0 && (digits.count-i) % 3 == 0 { result += "," }
        result.append(digit)
    }
    return result
}
