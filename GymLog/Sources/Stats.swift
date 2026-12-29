import SwiftUI
import Foundation

extension GymLog {
    var records:[Lift] {
        book.all.filter { book.best($0.id) != nil }
    }
    func points() -> [Workout] {
        let cutoff = Calendar.current.date(byAdding:.month,value: -[1,2,6,12,0][range],to:date) ?? date
        return book.history.filter { (range == 4 || $0.started >= cutoff) && $0.best(selected) != nil }
    }
    @ViewBuilder var progress: some View {
        HStack {
            title("Progress")
            Spacer()
            circle("calendar","History") { go("History") }
        }
        Button { choose(false) } label: {
            HStack(spacing:14) {
                symbol("dumbbell.fill")
                text(book.lift(selected).name,17,.semibold)
                Spacer()
                symbol("chevron.down",ink,15)
            }.padding(16).overlay(RoundedRectangle(cornerRadius:14).stroke(edge,lineWidth:1))
        }
        chart(points())
        text("Personal bests",21,.bold)
        if records.isEmpty {
            text("Finish a workout to see your heaviest sets here.",15,.medium,muted)
            primary("Go to training") { go("Train") }
        }
        ForEach(records,id:\.id) { item in
            Button { selected = item.id; range = 4 } label: {
                HStack(spacing:12) {
                    symbol("trophy.fill",item.id == selected ? red : ink,18).frame(width:42,height:42).background(item.id == selected ? tint : surface).cornerRadius(11)
                    text(item.name,15,.semibold)
                    Spacer()
                    sparkline(item.id)
                    text(book.weight(book.best(item.id) ?? 0),16,.bold)
                    symbol("chevron.right",muted,13)
                }.contentShape(Rectangle())
            }
        }
    }
    @ViewBuilder func sparkline(_ key:String) -> some View {
        let values = Array(book.history.compactMap { $0.best(key) }.suffix(10))
        if values.count > 1 {
            let low = values.min() ?? 0
            let span = max(1,(values.max() ?? 0) - low)
            Path { p in
                for i in values.indices {
                    let x = CGFloat(i) / CGFloat(values.count-1) * 44
                    let y = 21-CGFloat((values[i]-low) / span)*17
                    if i == 0 { p.move(to:CGPoint(x:x,y:y)) }
                    else { p.addLine(to:CGPoint(x:x,y:y)) }
                }
            }.stroke(red,lineWidth:2).frame(width:44,height:24)
        }
    }
    func chart(_ sessions:[Workout]) -> some View {
        let values = sessions.compactMap { $0.best(selected) }
        let delta = (values.last ?? 0) - (values.first ?? 0)
        return VStack(alignment:.leading,spacing:13) {
            caption("Max weight")
            HStack {
                text(values.max().map { book.show($0) } ?? "—",48,.bold).minimumScaleFactor(0.6)
                text(book.unit,22,.semibold,muted)
                Spacer()
                if values.count > 1 {
                    text((delta < 0 ? "−" : "+") + book.weight(abs(delta)),14,.bold,delta < 0 ? red : ink)
                        .padding(10).background(raised).clipShape(Capsule())
                }
            }
            if values.isEmpty {
                text("No sets in this period",15,.medium,muted).frame(maxWidth:.infinity,minHeight:120)
            } else {
                graph(values)
                HStack {
                    text(stamp(sessions[0].started),12,.medium,muted)
                    Spacer()
                    if sessions.count > 1 { text(stamp(sessions[sessions.count-1].started),12,.medium,muted) }
                }
            }
            HStack(spacing:3) {
                ForEach(0..<5,id:\.self) { i in
                    Button { range = i } label: {
                        text(["1M","2M","6M","1Y","All"][i],14,.semibold,range == i ? base : muted)
                            .frame(maxWidth:.infinity,minHeight:41).background(range == i ? ink : Color.clear).clipShape(Capsule())
                    }
                }
            }
        }.padding(17).background(surface).cornerRadius(17)
    }
    func graph(_ values:[Double]) -> some View {
        let low = max(0,(values.min() ?? 0)-5)
        let high = (values.max() ?? 0)+5
        return HStack(spacing:8) {
            VStack(alignment:.trailing) {
                text(book.show(high),11,.medium,muted)
                Spacer()
                text(book.show((low+high)/2),11,.medium,muted)
                Spacer()
                text(book.show(low),11,.medium,muted)
            }
            GeometryReader { g in
                let w = g.size.width-12
                let h = g.size.height-12
                let points = values.indices.map { i in
                    CGPoint(x:6+w*(values.count == 1 ? 0.5 : CGFloat(i)/CGFloat(values.count-1)),y:6+h*CGFloat((high-values[i])/(high-low)))
                }
                ZStack {
                    VStack { rule; Spacer(); rule; Spacer(); rule }.padding(.vertical,6)
                    Path { p in
                        p.move(to:CGPoint(x:points[0].x,y:h+6))
                        for point in points { p.addLine(to:point) }
                        p.addLine(to:CGPoint(x:points[points.count-1].x,y:h+6))
                        p.closeSubpath()
                    }.fill(LinearGradient(gradient:Gradient(colors:[red.opacity(0.4),red.opacity(0.01)]),startPoint:.top,endPoint:.bottom))
                    Path { p in
                        p.move(to:points[0])
                        for point in points.dropFirst() { p.addLine(to:point) }
                    }.stroke(red,lineWidth:3)
                    ForEach(points.indices,id:\.self) { i in
                        if i == points.count-1 || points.count < 25 {
                            Circle().fill(ink).frame(width:9,height:9).overlay(Circle().stroke(red,lineWidth:2)).position(points[i])
                        }
                    }
                }
            }
        }.frame(height:137)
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
                selected = session.lifts.first { !session.entries($0).isEmpty } ?? selected
                go("Progress")
            }
            Button { go("Delete") } label: { text("Delete workout",15,.semibold,red).frame(maxWidth:.infinity,minHeight:44) }
        }
    }
    @ViewBuilder var confirmation: some View {
        let delete = page == "Delete"
        let finish = page == "Finish"
        header(page + " workout?") { go(delete ? "Details" : "Workout") }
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
                    session.restUntil = nil
                    book.history.append(session)
                    book.active = nil
                    sessionIndex = book.history.count-1
                    savedIndex = sessionIndex
                    expanded = false
                    go("Details")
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
            Button { go(delete ? "Details" : "Workout") } label: { text("Cancel",16,.semibold).frame(maxWidth:.infinity,minHeight:46) }
        }
    }
}
