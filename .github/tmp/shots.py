p='GymLog/Sources/GymLog.swift';t=open(p).read()
a='''            .onAppear {
                date = Date()
                // Covers history'''
assert t.count(a)==1
t=t.replace(a,'''            .onAppear {
                shot()
                date = Date()
                // Covers history''')
t+='''
extension GymLog {
    func shot() {
        let want = ProcessInfo.processInfo.environment["SHOT"] ?? ""
        func done(_ name: String, _ keys: [String], _ days: Double) -> Workout {
            var w = Workout(name:name,lifts:keys,started:Date().addingTimeInterval(-86400*days))
            for k in keys { w.sets[k] = Array(repeating:Entry(pounds:95,reps:10),count:3) }
            w.ended = w.started.addingTimeInterval(2700)
            return w
        }
        if want != "new" {
            book.history = [done("Push",["chest","shoulder","dip","lateral"],6),done("Lower",["leg","ham","hip","calf"],2),done("Pull",["lat","row","curl"],1)]
        }
        book.active = nil
        if want.contains("dark") { book.appearance = 2 }
        suggest()
        DispatchQueue.main.asyncAfter(deadline:.now()+1.5) {
            if want == "upper" { chooseFocus("Upper") }
            if want == "swap" { swapLift(plan.lifts[0]) }
            if want == "muscles" { chooseFocus("Muscles") }
            if want == "mix" { change(to:book.plan("Muscles",muscles:["Chest","Core"])) }
            if want == "open" { chooseFocus("Open") }
            if want == "cues" { openRow = plan.lifts[1]; chooseFocus("Pull"); openRow = "lat" }
            if want == "start" { chooseFocus("Lower"); swapping = 0; place("squat"); begin() }
            if want == "active" { begin(); logSet(); go("Train") }
        }
    }
}
'''
open(p,'w').write(t)
