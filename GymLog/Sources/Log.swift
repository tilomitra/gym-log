import Foundation

struct Lift: Codable, Equatable {
    let id: String
    let name: String
    let muscle: String
    let cues: [String]
    var dumbbell: Bool { id == "curl" || id == "fly" }
    var equipment: String { cues.isEmpty ? "Custom" : dumbbell ? "Dumbbell" : "Machine" }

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
    Lift("calf","Calf raise","Calves",["Set the pad just above your knees and support the balls of your feet.","Lift your heels and pause at the top.","Lower your heels slowly through a comfortable range."])
]
let routines = ["Full Body A","Full Body B","Open"]
let plans = [[0,1,2,3,4,5,6],[1,7,8,9,10,11,12],[]]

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
    static func load() -> Logbook {
        guard let data = UserDefaults.standard.data(forKey:key) else { return Logbook() }
        return (try? JSONDecoder().decode(Logbook.self,from:data)) ?? Logbook()
    }
    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data,forKey:Self.key)
        }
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
