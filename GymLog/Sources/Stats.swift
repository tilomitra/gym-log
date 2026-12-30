import SwiftUI
import Foundation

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
        HStack {
            title("Progress",44)
            Spacer()
            circle("calendar","History") { go("History") }
        }
        segment(["Strength","Volume","Muscles"],metric) { metric = $0 }
        if metric == 2 { muscleReport }
        else {
            chart(points())
            rule
            if metric == 0 { personalBests }
            else {
                text("Volume by workout",21,.bold)
                text("Weight × reps, summed across all sets. Dumbbells use the weight of one dumbbell.",14,.medium,muted)
                ForEach(Array(book.history.indices.reversed().filter { i in
                    let start = Calendar.current.date(byAdding:.day,value: -7*weeks,to:date) ?? date
                    return weeks == 0 || book.history[i].started >= start
                }),id:\.self) { i in
                    Button { sessionIndex = i; go("Details") } label: {
                        HStack {
                            text(stamp(book.history[i].started),14,.medium,muted)
                            text(book.history[i].name,15,.bold)
                            Spacer()
                            text(whole(book.history[i].volume * book.scale) + " " + book.unit,15,.bold)
                            symbol("chevron.right",muted,14)
                        }.frame(minHeight:44)
                    }
                }
            }
        }
    }
    @ViewBuilder var personalBests: some View {
        HStack {
            text("Personal bests",21,.bold)
            Spacer()
            if records.count > 3 {
                Button { allBests.toggle() } label: {
                    text(allBests ? "Show less" : "See all",14,.semibold,muted).frame(height:44)
                }
            }
        }
        if records.isEmpty {
            text("Finish a workout to see your heaviest sets here.",15,.medium,muted)
            primary("Go to training") { go("Train") }
        }
        ForEach(Array(records.prefix(allBests ? records.count : 3)),id:\.id) { item in
            if let result = book.record(item.id) {
                Button { selected = item.id; range = 3 } label: {
                    HStack(spacing:12) {
                        if item.id == selected { medal.frame(width:48,height:48) }
                        else { equipmentIcon(item).frame(width:48,height:48).background(photo).cornerRadius(11) }
                        VStack(alignment:.leading,spacing:4) {
                            text(item.name,16,.bold)
                            text(stamp(result.0.started) + "  ·  \(result.1.reps) reps",13,.medium,muted)
                        }
                        Spacer()
                        text(book.weight(result.1.pounds),16,.bold)
                    }.contentShape(Rectangle())
                }
            }
        }
    }
    func axisLabel(_ pounds: Double) -> String {
        metric == 1 ? whole(pounds * book.scale) : book.show(pounds)
    }
    func chart(_ sessions:[Workout]) -> some View {
        let volume = metric == 1
        let values = sessions.map { volume ? $0.volume : ($0.best(selected) ?? 0) }
        let delta = (values.last ?? 0) - (values.first ?? 0)
        let total = volume ? values.reduce(0,+) : values.max() ?? 0
        return VStack(alignment:.leading,spacing:12) {
            HStack {
                if volume { text("All exercises",18,.bold) }
                else {
                    Button { choose(false) } label: {
                        HStack {
                            text(book.lift(selected).name,18,.bold).lineLimit(1)
                            symbol("chevron.down",ink,14)
                        }.frame(minHeight:44)
                    }
                }
                Spacer()
                text(volume ? "Total volume" : "Max weight",14,.medium,muted)
            }
            HStack(alignment:.lastTextBaseline,spacing:7) {
                title(values.isEmpty ? "—" : axisLabel(total),67)
                text(book.unit,21,.bold,muted)
                Spacer()
                if values.count > 1 {
                    VStack(alignment:.trailing,spacing:4) {
                        text((delta < 0 ? "−" : "+") + axisLabel(abs(delta)) + " " + book.unit,17,.bold,delta < 0 ? red : positive)
                        text("First to latest",12,.medium,muted)
                    }
                }
            }
            if values.isEmpty {
                text("No sets in this period",15,.medium,muted).frame(maxWidth:.infinity,minHeight:114)
            } else {
                graph(values)
                HStack {
                    text(stamp(sessions[0].started),12,.medium,muted)
                    Spacer()
                    if sessions.count > 1 { text(stamp(sessions[sessions.count-1].started),12,.medium,muted) }
                }
            }
            HStack(spacing:3) {
                ForEach(0..<4,id:\.self) { i in
                    Button { range = i } label: {
                        text(["4 weeks","8 weeks","12 weeks","All"][i],14,.semibold,range == i ? base : muted)
                            .lineLimit(1).minimumScaleFactor(0.8)
                            .frame(maxWidth:.infinity,minHeight:44).background(range == i ? ink : Color.clear).clipShape(Capsule())
                    }
                }
            }
        }
    }
    @ViewBuilder var muscleReport: some View {
        let counts = book.coverage(date)
        let peak = max(1,counts.filter { $0.key != "Other" }.values.max() ?? 1)
        HStack {
            text("Muscle coverage",21,.bold)
            Spacer()
            text("This week",14,.medium,muted)
        }
        MuscleMap(counts:counts,rest:muted.opacity(0.55),active:red,edge:base)
        HStack {
            Spacer()
            Circle().fill(red.opacity(0.4)).frame(width:10,height:10)
            text("Fewer sets",13,.medium,muted)
            Circle().fill(red).frame(width:10,height:10).padding(.leading,20)
            text("More sets",13,.medium,muted)
            Spacer()
        }
        rule
        HStack {
            text("Working sets",19,.bold)
            Spacer()
            text("\(counts.values.reduce(0,+)) total",14,.medium,muted)
        }
        ForEach(0..<3,id:\.self) { row in
            HStack(spacing:24) {
                ForEach(0..<2,id:\.self) { col in
                    let key = ["Legs","Back","Chest","Shoulders","Arms","Core"][row*2+col]
                    let amount = counts[key] ?? 0
                    VStack(spacing:7) {
                        HStack {
                            text(key,14,.semibold)
                            Spacer()
                            text(String(amount),14,.bold)
                        }
                        GeometryReader { g in
                            Capsule().fill(control)
                            Capsule().fill(red).frame(width:g.size.width*CGFloat(amount)/CGFloat(peak))
                        }.frame(height:5)
                    }
                }
            }
        }
        if let count = counts["Other"], count > 0 { text("Custom exercises · " + setCount(count),14,.semibold) }
        text("Each set counts toward its main muscle group. Custom sets are excluded from the map.",13,.medium,muted)
    }
    func graph(_ values:[Double]) -> some View {
        let volume = metric == 1
        let low = volume ? 0 : max(0,(values.min() ?? 0)-5)
        let high = (values.max() ?? 0)+5
        let ticks = (0...3).map { high - (high-low)*Double($0)/3 }
        return HStack(spacing:8) {
            GeometryReader { g in
                let h = g.size.height-12
                let inset = volume ? min(14,g.size.width/CGFloat(values.count)/2) : 10
                let w = max(0,g.size.width-2*inset)
                let points = values.indices.map { i in
                    CGPoint(x:inset+w*(values.count == 1 ? 0.5 : CGFloat(i)/CGFloat(values.count-1)),y:6+h*CGFloat((high-values[i])/(high-low)))
                }
                ZStack {
                    Path { grid in
                        for i in ticks.indices {
                            let y = 6+h*CGFloat(i)/3
                            grid.move(to:CGPoint(x:0,y:y))
                            grid.addLine(to:CGPoint(x:g.size.width,y:y))
                        }
                    }.stroke(edge,style:StrokeStyle(lineWidth:1,dash:[2,4]))
                    if volume {
                        let width = min(24,g.size.width/CGFloat(points.count)*0.7)
                        ForEach(points.indices,id:\.self) { i in
                            let height = max(1,h+6-points[i].y)
                            RoundedRectangle(cornerRadius:min(6,width/4))
                                .fill(i == points.count-1 ? red : muted.opacity(0.7))
                                .frame(width:width,height:height)
                                .position(x:points[i].x,y:h+6-height/2)
                        }
                    } else if let first = points.first, let last = points.last {
                        let line = Path { path in
                            path.move(to:first)
                            for (a,b) in zip(points,points.dropFirst()) {
                                let dx = (b.x-a.x)*0.42
                                path.addCurve(to:b,control1:CGPoint(x:a.x+dx,y:a.y),control2:CGPoint(x:b.x-dx,y:b.y))
                            }
                        }
                        Path { fill in
                            fill.addPath(line)
                            fill.addLine(to:CGPoint(x:last.x,y:h+6))
                            fill.addLine(to:CGPoint(x:first.x,y:h+6))
                            fill.closeSubpath()
                        }.fill(LinearGradient(gradient:Gradient(colors:[red.opacity(0.32),red.opacity(0.01)]),startPoint:.top,endPoint:.bottom))
                        line.stroke(red,lineWidth:3)
                        if points.count < 25 {
                            ForEach(points.indices.dropLast(),id:\.self) { i in
                                Circle().fill(base).frame(width:6,height:6).overlay(Circle().stroke(red,lineWidth:2)).position(points[i])
                            }
                        }
                        Circle().fill(red.opacity(0.18)).frame(width:22,height:22)
                            .overlay(Circle().fill(Color.white).frame(width:9,height:9).overlay(Circle().stroke(red,lineWidth:3))).position(last)
                    }
                }
            }
            VStack(alignment:.trailing,spacing:0) {
                ForEach(ticks.indices,id:\.self) { i in
                    if i > 0 { Spacer() }
                    text(axisLabel(ticks[i]),11,.medium,muted)
                }
            }
        }.frame(height:153)
    }
    @ViewBuilder var history: some View {
        title("History")
        if book.history.isEmpty {
            text("Your finished workouts will appear here.",16,.medium,muted)
            primary("Go to training") { go("Train") }
        }
        ForEach(Array(book.history.indices.reversed()),id:\.self) { i in
            let session = book.history[i]
            Button { sessionIndex = i; go("Details") } label: {
                HStack {
                    VStack(alignment:.leading,spacing:7) {
                        caption(stamp(session.started,year:true))
                        text(session.name,19,.bold)
                        text(summary(session),14,.medium,muted)
                    }
                    Spacer()
                    symbol("chevron.right",muted,15)
                }.padding(17).frame(maxWidth:.infinity,alignment:.leading).background(surface).cornerRadius(15)
            }
        }
    }
    func summary(_ session:Workout) -> String {
        let count = session.sets.values.filter { !$0.isEmpty }.count
        return clock(session.duration) + "  ·  " + String(count) + (count == 1 ? " exercise" : " exercises") + "  ·  " + String(session.count) + (session.count == 1 ? " set" : " sets")
    }
    @ViewBuilder var details: some View {
        header("Workout details") { go("History") }
        if book.history.indices.contains(sessionIndex) {
            let session = book.history[sessionIndex]
            if sessionIndex == savedIndex {
                HStack { symbol("checkmark.circle.fill",red); text("Workout saved",17,.bold) }
            }
            title(session.name)
            text(stamp(session.started,year:true),16,.bold)
            text(summary(session),14,.medium,muted)
            ForEach(session.lifts,id:\.self) { key in
                if !session.entries(key).isEmpty {
                    VStack(alignment:.leading,spacing:12) {
                        HStack {
                            text(book.lift(key).name,17,.bold)
                            Spacer()
                            text(book.weight(session.best(key) ?? 0),16,.bold)
                        }
                        ForEach(session.entries(key).indices,id:\.self) { i in
                            HStack {
                                text("Set \(i+1)",14,.medium,muted)
                                Spacer()
                                text(book.label(session.entries(key)[i]),15,.semibold)
                            }
                        }
                    }.padding(16).background(surface).cornerRadius(16)
                }
            }
            primary("View progress") {
                metric = 0
                selected = session.lifts.first { !session.entries($0).isEmpty } ?? selected
                go("Progress")
            }
            Button { go("Delete") } label: { text("Delete workout",15,.semibold,red).frame(maxWidth:.infinity,minHeight:44) }
        }
    }
    @ViewBuilder var confirmation: some View {
        let delete = page == "Delete"
        let finish = page == "Finish"
        header(page + " workout?") { go(delete ? "Details" : finishBack) }
        if finish {
            title(active.name)
            text(summary(active),16,.medium,muted)
            if active.count == 0 {
                text("Log at least one set before saving.",17,.semibold)
                primary("Back to workout") { go("Workout") }
            } else {
                text("Only logged sets will be saved.",16,.medium,muted)
                primary("Save workout","checkmark") {
                    var session = active
                    guard session.count > 0 else { return }
                    session.ended = Date()
                    session.startRest(0,at:Date())
                    book.history.append(session)
                    book.active = nil
                    sessionIndex = book.history.count-1
                    savedIndex = sessionIndex
                    expanded = false
                    go("Summary")
                }
            }
            Button { go("Discard") } label: { text("Discard workout",16,.semibold,red).frame(maxWidth:.infinity,minHeight:48) }
        } else {
            text(delete ? "Remove this session and its sets from history and progress?" : "All sets from this workout will be lost.",17,.medium)
            primary(delete ? "Delete workout" : "Discard workout","trash") {
                if delete {
                    if book.history.indices.contains(sessionIndex) { book.history.remove(at:sessionIndex) }
                    savedIndex = -1
                    go("History")
                } else {
                    book.active = nil
                    go("Train")
                }
            }
            Button { go(delete ? "Details" : finishBack) } label: { text("Cancel",16,.semibold).frame(maxWidth:.infinity,minHeight:46) }
        }
    }
}

extension GymLog {
    @ViewBuilder var celebration: some View {
        if let session = book.history.last {
            let wins = book.improvements(book.history.count-1)
            let count = book.weeklyHistory(date).count
            let volume = whole(session.volume * book.scale)
            VStack(spacing:20) {
                HStack {
                    circle("xmark","Done") { go("Train") }
                    Spacer()
                    caption(session.name)
                    Spacer()
                    #if os(iOS)
                    ShareLink(item:"\(session.name) · \(setCount(session.count)) · \(volume) \(book.unit) of volume · \(clock(session.duration))") {
                        symbol("square.and.arrow.up").frame(width:44,height:44).background(surface).clipShape(Circle())
                    }.accessibilityLabel("Share workout")
                    #endif
                }
                ZStack {
                    ForEach(0..<24,id:\.self) { index in
                        let angle = Double(index)*2.4
                        let radius = CGFloat(111+index%5*7)
                        Rectangle().fill(index % 3 == 0 ? muted : red).frame(width:2,height:7)
                            .rotationEffect(.degrees(Double(index*77)))
                            .offset(x:CGFloat(cos(angle))*radius,y:CGFloat(sin(angle))*radius*0.71)
                    }
                    #if os(iOS)
                    RecordMedal()
                    #else
                    medal.frame(width:204,height:204)
                    #endif
                }.frame(maxWidth:.infinity,minHeight:214)
                title("Workout complete",43)
                text("\(count) of \(book.goal) this week." + (count >= book.goal ? " Goal reached." : ""),17,.semibold,muted)
                HStack(spacing:8) {
                    summaryItem(clock(session.duration),"Duration")
                    Rectangle().fill(edge).frame(width:1,height:46)
                    summaryItem(String(session.count),"Sets")
                    Rectangle().fill(edge).frame(width:1,height:46)
                    summaryItem(volume,"Volume (\(book.unit))")
                }.padding(.vertical,10)
                ForEach(wins,id:\.self) { key in
                    if let old = book.previousBest(key,before:book.history.count-1), let entry = session.topSet(key) {
                        VStack(spacing:14) {
                            HStack {
                                symbol("trophy",red)
                                text(book.lift(key).name + " record",16,.bold)
                                Spacer()
                                text("+" + book.weight(entry.pounds-old),15,.bold,positive)
                            }
                            HStack {
                                text(book.label(entry),19,.bold)
                                Spacer()
                                text("Previous best  " + book.weight(old),13,.medium,muted)
                            }
                        }.padding(18).background(surface).cornerRadius(18)
                    }
                }
                Button { go("Details") } label: {
                    text("Review logged sets",15,.semibold,muted).frame(height:44)
                }
                primary("View progress") {
                    selected = wins.first ?? session.lifts.first { !session.entries($0).isEmpty } ?? selected
                    metric = 0
                    range = 1
                    go("Progress")
                }
                Button { go("Train") } label: { text("Done",16,.bold).frame(height:44) }
            }.frame(maxWidth:.infinity)
        }
    }
    func summaryItem(_ value:String, _ label:String) -> some View {
        VStack(spacing:6) {
            title(value,29)
            text(label,13,.medium,muted)
        }.frame(maxWidth:.infinity)
    }
}

#if os(iOS)
private struct RecordMedal: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var visible = false

    var body: some View {
        artwork("award").scaledToFit().frame(width:204,height:204)
            .shadow(color:Color.red.opacity(0.20),radius:35)
            .scaleEffect(visible || reduceMotion ? 1 : 0.7)
            .rotation3DEffect(.degrees(visible || reduceMotion ? 0 : -65),axis:(x:0,y:1,z:0))
            .onAppear {
                withAnimation(.spring(duration:0.65,bounce:0.28)) { visible = true }
            }
            .accessibilityHidden(true)
    }
}
#endif
