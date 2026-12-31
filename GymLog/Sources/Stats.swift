import SwiftUI
import Foundation

struct PastSet: Equatable {
    var key: String
    var index: Int
    // The workout before this set was opened, for Undo.
    var before: Workout
    var change: String
}
struct PastUndo: Equatable {
    var change: String
    var before: Workout
}

extension GymLog {
    var records:[Lift] {
        book.all.filter { book.best($0.id) != nil }
    }
    var weeks: Int { [4,8,12,0][range] }
    func points() -> [Workout] {
        let cutoff = Calendar.current.date(byAdding:.day,value: -7*weeks,to:date) ?? date
        return book.history.filter { (weeks == 0 || $0.started >= cutoff) && (metric == 1 || $0.best(selected) != nil) }
    }
    @ViewBuilder var progress: some View {
        #if !os(iOS)
        text("Progress",30,.medium)
        #endif
        segment(["Strength","Volume","Muscles"],metric) { metric = $0 }
        if metric == 2 { muscleReport }
        else {
            chart(points())
            if metric == 0 { personalBests }
            else { volumeList }
        }
    }
    @ViewBuilder var volumeList: some View {
        VStack(alignment:.leading,spacing:4) {
            text("By workout",17,.medium)
            text("Weight × reps, summed across all sets. Dumbbells use the weight of one dumbbell.",15,.regular,muted)
            ForEach(Array(book.history.indices.reversed().filter { i in
                let start = Calendar.current.date(byAdding:.day,value: -7*weeks,to:date) ?? date
                return weeks == 0 || book.history[i].started >= start
            }),id:\.self) { i in
                Button { sessionIndex = i; go("Details") } label: {
                    HStack {
                        VStack(alignment:.leading,spacing:2) {
                            text(book.history[i].name,17)
                            text(stamp(book.history[i].started),15,.regular,muted)
                        }
                        Spacer()
                        text(whole(book.history[i].volume * book.scale) + " " + book.unit,17,.regular,muted)
                    }.frame(minHeight:64).contentShape(Rectangle())
                }
            }
        }
    }
    @ViewBuilder var personalBests: some View {
        let fresh = book.freshRecords
        VStack(alignment:.leading,spacing:4) {
            text("Personal bests",17,.medium)
            if records.isEmpty {
                text("Finish a workout to see your heaviest sets here.",15,.regular,muted)
            }
            ForEach(records,id:\.id) { item in
                if let result = book.record(item.id) {
                    Button { withAnimation(spring) { selected = item.id; range = 3 } } label: {
                        HStack(spacing:16) {
                            equipmentIcon(item).frame(width:56,height:56)
                            VStack(alignment:.leading,spacing:2) {
                                text(item.name,17)
                                text(stamp(result.0.started) + " · \(result.1.reps) reps",15,.regular,muted)
                            }
                            Spacer()
                            text(book.weight(result.1.pounds),17,.regular,fresh.contains(item.id) ? red : muted)
                        }.frame(minHeight:68)
                            .background(RoundedRectangle(cornerRadius:16).fill(selected == item.id ? surface : Color.clear).padding(.horizontal,-10))
                            .contentShape(Rectangle())
                    }.accessibilityLabel(item.name + ", " + book.weight(result.1.pounds) + (fresh.contains(item.id) ? ", new record" : ""))
                        .accessibilityAddTraits(selected == item.id ? .isSelected : [])
                }
            }
        }
    }
    func axisLabel(_ pounds: Double) -> String {
        metric == 1 ? whole(pounds * book.scale) : book.show(pounds)
    }
    var rangeNames: [String] { ["4 weeks","8 weeks","12 weeks","All time"] }
    @ViewBuilder var rangeMenu: some View {
        #if os(iOS)
        Menu {
            Picker("Period",selection:Binding(get:{ range },set:{ i in withAnimation(spring) { range = i } })) {
                ForEach(rangeNames.indices,id:\.self) { Text(rangeNames[$0]).tag($0) }
            }
        } label: {
            HStack(spacing:5) { text(rangeNames[range]); symbol("chevron.up.chevron.down",muted,11) }.frame(minHeight:44).contentShape(Rectangle())
        }.accessibilityLabel("Period, " + rangeNames[range])
        #else
        Button { range = (range+1)%4 } label: { text(rangeNames[range]).frame(minHeight:44) }
        #endif
    }
    func chart(_ sessions:[Workout]) -> some View {
        let volume = metric == 1
        let values = sessions.map { volume ? $0.volume : ($0.best(selected) ?? 0) }
        let delta = (values.last ?? 0) - (values.first ?? 0)
        let total = volume ? values.reduce(0,+) : values.max() ?? 0
        return VStack(alignment:.leading,spacing:6) {
            HStack {
                if volume { text("Total volume",15,.regular,muted) }
                else {
                    Button { choose(false) } label: {
                        HStack(spacing:5) {
                            text(book.lift(selected).name + ", max weight",15,.regular,muted).lineLimit(1)
                            symbol("chevron.down",muted,11)
                        }.frame(minHeight:44).contentShape(Rectangle())
                    }.accessibilityHint("Chooses another exercise")
                }
                Spacer()
                rangeMenu
            }.frame(minHeight:44)
            HStack(alignment:.lastTextBaseline,spacing:6) {
                figure(values.isEmpty ? "–" : axisLabel(total),56)
                text(book.unit,17,.regular,muted)
                Spacer()
                if values.count > 1 {
                    text((delta < 0 ? "−" : "+") + axisLabel(abs(delta)) + " " + book.unit + " since " + stamp(sessions[0].started))
                }
            }
            if values.isEmpty {
                text("No sets in this period",15,.regular,muted).frame(maxWidth:.infinity,minHeight:150)
            } else {
                graph(values,record:!volume && book.freshRecords.contains(selected))
                HStack {
                    text(stamp(sessions[0].started),13,.regular,muted)
                    Spacer()
                    if sessions.count > 1 { text(stamp(sessions[sessions.count-1].started),13,.regular,muted) }
                }
            }
        }
    }
    func graph(_ values:[Double], record: Bool) -> some View {
        let low = values.min() ?? 0
        let span = max(1,(values.max() ?? 0)-low)
        return GeometryReader { g in
            let points = values.indices.map { i in
                CGPoint(x:8+(g.size.width-16)*(values.count == 1 ? 0.5 : CGFloat(i)/CGFloat(values.count-1)),
                        y:10+(g.size.height-20)*CGFloat(values.count == 1 ? 0.5 : 1-(values[i]-low)/span))
            }
            Path { path in
                guard let first = points.first else { return }
                path.move(to:first)
                for point in points.dropFirst() { path.addLine(to:point) }
            }.stroke(ink,style:StrokeStyle(lineWidth:2.5,lineCap:.round,lineJoin:.round))
            if let last = points.last {
                Circle().fill(record ? red : ink).frame(width:12,height:12)
                    .background(Circle().fill(base).frame(width:18,height:18)).position(last)
            }
        }.frame(height:150)
            .accessibilityElement(children:.ignore)
            .accessibilityLabel("Trend over \(values.count) workouts, from " + axisLabel(values.first ?? 0) + " to " + axisLabel(values.last ?? 0) + " " + book.unit)
    }
    @ViewBuilder var muscleReport: some View {
        let counts = book.coverage(date)
        let peak = max(1,counts.filter { $0.key != "Other" }.values.max() ?? 1)
        HStack {
            VStack(alignment:.leading,spacing:2) {
                text("Muscle coverage",17,.medium)
                text("This week",15,.regular,muted)
            }
            Spacer()
            figureMenu
        }
        MuscleMap(counts:counts,female:book.female ?? false,rest:edge,active:accent,edge:base).id(book.female ?? false)
        muscleScale(counts)
        HStack {
            text("Working sets",17,.medium)
            Spacer()
            text("\(counts.values.reduce(0,+)) total",15,.regular,muted)
        }
        ForEach(0..<3,id:\.self) { row in
            HStack(spacing:24) {
                ForEach(0..<2,id:\.self) { col in
                    let key = ["Legs","Back","Chest","Shoulders","Arms","Core"][row*2+col]
                    let amount = counts[key] ?? 0
                    VStack(spacing:7) {
                        HStack {
                            text(key,15,.regular)
                            Spacer()
                            text(String(amount),15,.regular)
                        }
                        GeometryReader { g in
                            Capsule().fill(edge)
                            Capsule().fill(ink).frame(width:g.size.width*CGFloat(amount)/CGFloat(peak))
                        }.frame(height:5)
                    }
                }
            }
        }
        if let count = counts["Other"], count > 0 { text("Custom exercises · " + setCount(count),15,.regular) }
        text("Each set counts toward its main muscle group. Custom sets are excluded from the map.",13,.regular,muted)
    }
    @ViewBuilder var figureMenu: some View {
        let female = book.female ?? false
        #if os(iOS)
        Menu {
            Picker("Figure",selection:Binding(get:{ female },set:{ book.female = $0 })) {
                Text("Male").tag(false)
                Text("Female").tag(true)
            }
        } label: {
            HStack(spacing:5) { text(female ? "Female" : "Male"); symbol("chevron.up.chevron.down",muted,11) }.frame(minHeight:44).contentShape(Rectangle())
        }.accessibilityLabel("Figure, " + (female ? "female" : "male"))
        #else
        Button { book.female = !female } label: { text(female ? "Female" : "Male").frame(minHeight:44) }
        #endif
    }
    // What the map's shades mean, in sets already done, so it can't be read as advice.
    @ViewBuilder func muscleScale(_ counts: [String:Int]) -> some View {
        let peak = counts.filter { $0.key != "Other" }.values.max() ?? 0
        HStack(spacing:8) {
            Circle().fill(edge).frame(width:10,height:10)
            text("Not trained",13,.regular,muted)
            if peak > 0 {
                if peak > 1 { text("1",13,.regular,muted).padding(.leading,16) }
                Capsule().fill(LinearGradient(colors:[accent.opacity(0.33+0.67/Double(peak)),accent],startPoint:.leading,endPoint:.trailing))
                    .background(Capsule().fill(edge)).frame(width:peak > 1 ? 72 : 10,height:10).padding(.leading,peak > 1 ? 0 : 16)
                text(setCount(peak) + " done",13,.regular,muted)
            }
        }.frame(maxWidth:.infinity)
            .accessibilityElement(children:.ignore)
            .accessibilityLabel(peak > 0 ? "Map shading runs from gray, not trained, to full blue, " + setCount(peak) + " done" : "No muscles trained yet this week")
    }
    @ViewBuilder var history: some View {
        #if !os(iOS)
        text("History",30,.medium)
        #endif
        if book.history.isEmpty {
            text("Your finished workouts will appear here.",17,.regular,muted)
            primary("Go to training") { go("Train") }
        }
        VStack(spacing:0) {
            ForEach(Array(book.history.indices.reversed()),id:\.self) { i in
                let session = book.history[i]
                Button { sessionIndex = i; go("Details") } label: {
                    HStack {
                        VStack(alignment:.leading,spacing:3) {
                            text(session.name,17)
                            text(summary(session),15,.regular,muted)
                        }
                        Spacer()
                        text(stamp(session.started),15,.regular,muted)
                    }.frame(maxWidth:.infinity,minHeight:76,alignment:.leading).contentShape(Rectangle())
                }
            }
        }
    }
    func summary(_ session:Workout) -> String {
        let minutes = session.duration/60
        return (minutes < 1 ? "Under 1 min" : String(minutes) + " min") + " · " + setCount(session.count)
    }
    @ViewBuilder var details: some View {
        header("Workout details") { go("History") }
        if book.history.indices.contains(sessionIndex) {
            let session = book.history[sessionIndex]
            let wins = book.improvements(sessionIndex)
            VStack(alignment:.leading,spacing:4) {
                text(session.name,28,.medium)
                text(stamp(session.started,year:true) + " · " + summary(session),15,.regular,muted)
            }
            #if !os(iOS)
            undoBar
            #endif
            ForEach(session.lifts.filter { !session.entries($0).isEmpty },id:\.self) { key in
                let rows = session.entries(key)
                let top = wins.contains(key) ? rows.firstIndex { $0.pounds == session.best(key) } : nil
                VStack(alignment:.leading,spacing:0) {
                    text(book.lift(key).name,17,.medium).padding(.bottom,4)
                    ForEach(rows.indices,id:\.self) { i in pastRow(key,i,rows[i],record:i == top) }
                    Button { withAnimation(spring) { addPastSet(key) } } label: {
                        HStack(spacing:8) { symbol("plus",nil,14); text("Add set",16,.medium) }
                            .frame(minHeight:44).contentShape(Rectangle())
                    }.accessibilityLabel("Add set to " + book.lift(key).name)
                }
            }
            Button { choose(true) } label: {
                HStack(spacing:8) { symbol("plus",nil,16); text("Add exercise",17,.medium) }
                    .frame(maxWidth:.infinity,minHeight:44,alignment:.leading).contentShape(Rectangle())
            }
            primary("View progress") {
                metric = 0
                selected = session.lifts.first { !session.entries($0).isEmpty } ?? selected
                go("Progress")
            }
            #if os(iOS)
            quiet("Delete workout",red) { go("Delete") }
                .confirmationDialog("Delete this workout?",isPresented:Binding(get:{ page == "Delete" },set:{ if !$0 && page == "Delete" { page = root } }),titleVisibility:.visible) {
                    Button("Delete workout",role:.destructive) { deleteSession() }
                } message: { Text("This removes the session and its sets from history and progress" + (session.healthID == nil ? "." : ", and from Apple Health.")) }
            #else
            quiet("Delete workout",red) { go("Delete") }
            #endif
        }
    }
    // MARK: Editing a finished workout

    // The set that the steppers and the keypad change: one from a finished workout, or the next one to log.
    var working: Entry {
        get {
            guard let past, inPastWorkout(past.key) else { return draft }
            let rows = book.history[sessionIndex].entries(past.key)
            return rows.indices.contains(past.index) ? rows[past.index] : draft
        }
        nonmutating set {
            guard let past else { draft = newValue; return }
            guard inPastWorkout(past.key), book.history[sessionIndex].entries(past.key).indices.contains(past.index) else { return }
            book.history[sessionIndex].sets[past.key]?[past.index] = newValue
        }
    }
    func inPastWorkout(_ key: String) -> Bool {
        root == "Details" && book.history.indices.contains(sessionIndex) && !book.history[sessionIndex].entries(key).isEmpty
    }
    func openPastSet(_ key: String, _ index: Int) {
        let same = past?.key == key && past?.index == index
        closePastSet()
        if !same { past = PastSet(key:key,index:index,before:book.history[sessionIndex],change:"Set \(index+1) changed") }
    }
    // Changes are already saved. Closing the set offers to undo them.
    func closePastSet() {
        guard let edit = past else { return }
        past = nil
        if book.history.indices.contains(sessionIndex), book.history[sessionIndex].sets != edit.before.sets {
            undo = PastUndo(change:edit.change,before:edit.before)
        }
    }
    func addPastSet(_ key: String) {
        closePastSet()
        guard book.history.indices.contains(sessionIndex) else { return }
        let before = book.history[sessionIndex]
        let index = before.entries(key).count
        book.history[sessionIndex].add(book.extraSet(key,in:sessionIndex),to:key)
        past = PastSet(key:key,index:index,before:before,change:index == 0 ? book.lift(key).name + " added" : "Set \(index+1) added")
    }
    func removePastSet() {
        guard let edit = past, book.history.indices.contains(sessionIndex) else { return }
        // A workout without sets has nothing to show, so its last set goes with it.
        if book.history[sessionIndex].count == 1 { go("Delete"); return }
        book.history[sessionIndex].removeSet(edit.key,edit.index)
        let gone = book.history[sessionIndex].entries(edit.key).isEmpty
        past?.change = gone ? book.lift(edit.key).name + " removed" : "Set \(edit.index+1) deleted"
        closePastSet()
    }
    func undoPastChange() {
        guard let last = undo, book.history.indices.contains(sessionIndex) else { return }
        book.history[sessionIndex].lifts = last.before.lifts
        book.history[sessionIndex].sets = last.before.sets
        undo = nil
    }
    func pastRow(_ key: String, _ i: Int, _ entry: Entry, record: Bool) -> some View {
        let open = past?.key == key && past?.index == i
        return VStack(spacing:0) {
            Button { withAnimation(spring) { openPastSet(key,i) } } label: {
                HStack(spacing:10) {
                    text("Set \(i+1)",16,.regular,muted)
                    Spacer()
                    text(book.label(entry),16,.regular,record ? red : ink)
                    symbol("chevron.right",muted,14).rotationEffect(.degrees(open ? 90 : 0))
                }.frame(minHeight:44).contentShape(Rectangle())
            }.accessibilityLabel("Set \(i+1), " + book.label(entry) + (record ? ", new max weight" : ""))
                .accessibilityHint(open ? "Closes this set" : "Edits this set")
            if open {
                VStack(spacing:8) {
                    counter(true)
                    counter(false)
                    HStack(spacing:8) {
                        quiet(book.history[sessionIndex].count == 1 ? "Delete workout" : "Delete set",red) { withAnimation(spring) { removePastSet() } }
                        quiet("Done") { withAnimation(spring) { closePastSet() } }
                    }
                }.padding(14).background(surface).clipShape(RoundedRectangle(cornerRadius:32,style:.continuous))
                    .padding(.top,4).padding(.bottom,10).id("edit")
                    .transition(.opacity.combined(with:.move(edge:.top)))
            }
        }.clipped()
    }
    @ViewBuilder var undoBar: some View {
        if let undo, past == nil {
            let bar = HStack(spacing:14) {
                text(undo.change)
                Button { withAnimation(spring) { undoPastChange() } } label: {
                    text("Undo",15,.medium).frame(minHeight:44).contentShape(Rectangle())
                }
            }.padding(.horizontal,20)
            #if os(iOS)
            bar.glassEffect(.regular.interactive(),in:.capsule).padding(.bottom,8).transition(.opacity)
            #else
            bar.background(surface).clipShape(Capsule())
            #endif
        }
    }
    #if os(iOS)
    var pastWorkout: some View {
        ScrollViewReader { proxy in
            screen("Workout details") { details }
                .toolbarTitleDisplayMode(.inline)
                .safeAreaInset(edge:.bottom) { undoBar }
                .onChange(of:past.map { $0.key + " " + String($0.index) }) { _, open in
                    guard open != nil else { return }
                    // The steppers have to be on screen before the page can scroll to them.
                    Task { @MainActor in withAnimation(spring) { proxy.scrollTo("edit") } }
                }
        }
    }
    #endif
    func deleteSession() {
        book.delete(sessionIndex)
        savedIndex = -1
        go(tab)
        #if os(iOS)
        syncHealth()
        #endif
    }
    func discard() {
        book.active = nil
        suggest()
        go("Train")
    }
    func saveWorkout() {
        var session = active
        guard session.count > 0 else { return }
        session.ended = Date()
        session.startRest(0,at:Date())
        book.finish(session)
        sessionIndex = book.history.count-1
        savedIndex = sessionIndex
        go("Summary")
        book.active = nil
        suggest()
        #if os(iOS)
        syncHealth()
        #endif
    }
    @ViewBuilder var confirmation: some View {
        #if os(iOS)
        finishContent
            .confirmationDialog("Discard this workout?",isPresented:Binding(get:{ page == "Discard" },set:{ if !$0 && page == "Discard" { page = "Finish" } }),titleVisibility:.visible) {
                Button("Discard workout",role:.destructive) { discard() }
            } message: { Text("All sets from this workout will be lost.") }
        #else
        header(page + " workout?") { go(page == "Delete" ? "Details" : finishBack) }
        if page == "Finish" { finishContent }
        else {
            text(page == "Delete" ? "Remove this session and its sets from history and progress?" : "All sets from this workout will be lost.",17)
            primary(page + " workout") { if page == "Delete" { deleteSession() } else { discard() } }
        }
        #endif
    }
    var finishContent: some View {
        let wins = active.lifts.filter { key in
            let rows = active.entries(key)
            return rows.indices.contains { book.isRecord(key,$0,in:rows) }
        }
        return VStack(spacing:18) {
            totals(active)
            if wins.count == 1 { text("New max weight, " + book.lift(wins[0]).name.lowercased(),16,.medium,red) }
            else if wins.count > 1 { text("\(wins.count) new max weights",16,.medium,red) }
            text(active.count == 0 ? "Log at least one set before saving." : "Only logged sets will be saved.",15,.regular,muted)
            if active.count > 0 { primary("Save workout") { saveWorkout() } }
            else { primary("Keep training") { go(finishBack) } }
            quiet("Discard workout",red) { go("Discard") }
        }.frame(maxWidth:.infinity)
    }
    func totals(_ session: Workout) -> some View {
        HStack(spacing:8) {
            summaryItem(clock(session.duration),"Time")
            summaryItem(String(session.count),"Sets")
            summaryItem(whole(session.volume * book.scale),"Volume (\(book.unit))")
        }
    }
}

extension GymLog {
    #if os(iOS)
    @ViewBuilder var shareButton: some View {
        if let session = book.history.last {
            ShareLink(item:"\(session.name) · \(setCount(session.count)) · \(whole(session.volume * book.scale)) \(book.unit) of volume · \(clock(session.duration))")
                .accessibilityLabel("Share workout")
        }
    }
    #endif
    @ViewBuilder var celebration: some View {
        if let session = book.history.last {
            let wins = book.freshRecords
            let count = book.weeklyHistory(date).count
            VStack(spacing:24) {
                #if os(iOS)
                if wins.isEmpty { FinishMark(ink:ink,base:base) } else { RecordMedal() }
                #else
                circle("xmark","Done") { go("Train") }
                #endif
                VStack(spacing:6) {
                    text("Workout complete",28,.medium)
                    text("\(count) of \(book.goal) this week." + (count >= book.goal ? " Goal reached." : ""),16,.regular,muted)
                }
                totals(session)
                VStack(spacing:14) {
                    ForEach(wins,id:\.self) { key in
                        if let old = book.previousBest(key,before:book.history.count-1), let entry = session.topSet(key) {
                            HStack {
                                VStack(alignment:.leading,spacing:2) {
                                    text(book.lift(key).name,17)
                                    text("Previous best " + book.weight(old),15,.regular,muted)
                                }
                                Spacer()
                                text(book.label(entry),17,.medium,red)
                            }.accessibilityElement(children:.combine)
                        }
                    }
                }
                VStack(spacing:4) {
                    primary("Done") { go("Train") }
                    HStack(spacing:0) {
                        quiet("Review sets",muted) { tab = "History"; go("Details") }
                        quiet("View progress",muted) {
                            selected = wins.first ?? session.lifts.first { !session.entries($0).isEmpty } ?? selected
                            metric = 0
                            range = 1
                            go("Progress")
                        }
                    }
                }
            }.padding(.top,24).padding(.bottom,12).frame(maxWidth:.infinity)
        }
    }
    func summaryItem(_ value:String, _ label:String) -> some View {
        VStack(spacing:4) {
            figure(value,26)
            text(label,13,.regular,muted)
        }.frame(maxWidth:.infinity).accessibilityElement(children:.combine)
    }
}

#if os(iOS)
private struct FinishMark: View {
    let ink: Color
    let base: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var visible = false

    var body: some View {
        Image(systemName:"checkmark").font(.system(size:34)).foregroundStyle(base)
            .frame(width:88,height:88).background(ink,in:.circle)
            .scaleEffect(visible || reduceMotion ? 1 : 0.6)
            .onAppear { withAnimation(.spring(duration:0.6,bounce:0.4)) { visible = true } }
            .accessibilityHidden(true)
    }
}
private struct RecordMedal: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var visible = false

    var body: some View {
        artwork("award").scaledToFit().frame(width:172,height:172)
            .scaleEffect(visible || reduceMotion ? 1 : 0.7)
            .rotation3DEffect(.degrees(visible || reduceMotion ? 0 : -65),axis:(x:0,y:1,z:0))
            .onAppear { withAnimation(.spring(duration:0.65,bounce:0.28)) { visible = true } }
            .accessibilityHidden(true)
    }
}
#endif
