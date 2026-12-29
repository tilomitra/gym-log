import SwiftUI
import Foundation
#if os(iOS)
import UIKit
#endif

extension GymLog {
    func begin(_ keys:[String]) {
        guard !keys.isEmpty, book.active == nil else { return }
        book.active = Workout(name:routines[routine],lifts:keys)
        select(0)
    }
    func select(_ index:Int) {
        guard active.lifts.indices.contains(index) else { return }
        book.active?.position = index
        editing = -1
        resetDraft()
        go("Workout")
    }
    func resetDraft() {
        draft = book.suggestion(id,entries.count)
        editing = -1
    }
    func logSet() {
        var current = active
        guard !id.isEmpty, draft.pounds >= 0, draft.reps > 0 else { return }
        if entries.indices.contains(editing) {
            current.sets[id]?[editing] = draft
        } else {
            current.sets[id,default:[]].append(draft)
            if book.rest > 0 { current.restUntil = Date().addingTimeInterval(Double(book.rest)) }
        }
        book.active = current
        resetDraft()
        #if os(iOS)
        UIImpactFeedbackGenerator(style:.medium).impactOccurred()
        #endif
    }
    func removeSet() {
        guard entries.indices.contains(editing) else { return }
        book.active?.sets[id]?.remove(at:editing)
        book.active?.restUntil = nil
        resetDraft()
    }
    func showGuide(_ key:String) {
        back = page
        guideID = key
        paused = false
        note = book.notes[key] ?? ""
        go("Guide")
    }
    func choose(_ add:Bool) {
        back = page
        adding = add
        name = ""
        search = ""
        go("Select")
    }
    func pick(_ key:String) {
        if !adding {
            selected = key
            go("Progress")
        } else if book.active == nil {
            begin([key])
        } else if let i = active.lifts.firstIndex(of:key) {
            select(i)
        } else {
            book.active?.lifts.append(key)
            select(active.lifts.count-1)
        }
    }
    @ViewBuilder var picker: some View {
        header(adding ? "Add exercise" : "Choose exercise") { go(back) }
        TextField("Find an exercise",text:$search).padding(14).background(surface).cornerRadius(12)
        if adding {
            HStack {
                TextField("Custom exercise name",text:$name)
                circle("plus","Add custom exercise") {
                    let clean = String(name.trimmingCharacters(in:.whitespacesAndNewlines).prefix(50))
                    if clean.isEmpty { error = "Enter a name to add an exercise." }
                    else if let item = book.all.first(where:{ $0.name.lowercased() == clean.lowercased() }) { pick(item.id) }
                    else {
                        let key = "custom" + String(book.custom.count)
                        book.custom.append(Lift(key,clean,"Other"))
                        pick(key)
                    }
                }
            }
            if !error.isEmpty { text(error,14,.medium,red) }
        }
        ForEach(book.all.filter { search.isEmpty || ($0.name+" "+$0.equipment+" "+$0.muscle).lowercased().contains(search.lowercased()) },id:\.id) { item in
            liftRow(item.id,item.muscle) { pick(item.id) }
        }
    }
    @ViewBuilder var guide: some View {
        let item = book.lift(guideID)
        header(item.name) { go(back) }
        if !item.cues.isEmpty {
            Button { paused.toggle() } label: {
                ZStack(alignment:.bottomLeading) {
                    #if os(iOS)
                    Motion(id:item.id,paused:paused).aspectRatio(1,contentMode:.fit)
                    #else
                    Motion(id:item.id,paused:paused).frame(width:278,height:278)
                    #endif
                    HStack {
                        symbol(paused ? "play.fill" : "pause.fill",.white,14)
                        text(paused ? "Play" : "Pause",14,.semibold,.white)
                    }.padding(12).background(Color.black).clipShape(Capsule()).padding(14)
                }.clipShape(RoundedRectangle(cornerRadius:20)).frame(maxWidth:.infinity)
            }
            text("How to do it",21,.bold)
            ForEach(item.cues.indices,id:\.self) { i in
                HStack(alignment:.top,spacing:13) {
                    text(String(i+1),14,.bold).frame(width:30,height:30).background(surface).clipShape(Circle())
                    text(item.cues[i],15,.medium).fixedSize(horizontal:false,vertical:true)
                }
            }
        }
        caption("My setup")
        TextField("Seat, grip or other notes",text:$note).padding(14).background(surface).cornerRadius(12)
            .onChange(of:note) { updated in book.notes[guideID] = updated }
        primary(back == "Workout" ? "Back to workout" : "Back to training") { go(back) }
    }
    @ViewBuilder var workout: some View {
        if !id.isEmpty {
            workoutHeader
            liftHeader
            setTable
            adjusters
            primary(editing < 0 ? "Log set \(entries.count+1)" : "Save set \(editing+1)","checkmark") { logSet() }
            if editing >= 0 {
                HStack {
                    Button { resetDraft() } label: { text("Cancel edit",15,.semibold).frame(height:44) }
                    Spacer()
                    Button { removeSet() } label: { text("Delete set",15,.semibold,red).frame(height:44) }
                }
            } else {
                restInfo
                if let best = active.best(id), let past = book.best(id), best > past {
                    HStack {
                        symbol("trophy.fill",red)
                        text("New best!  " + book.weight(best),16,.bold)
                    }.padding(14).frame(maxWidth:.infinity,alignment:.leading).background(tint).cornerRadius(13)
                }
            }
            workoutList
        }
    }
    @ViewBuilder var workoutHeader: some View {
        HStack {
            circle("chevron.down","Minimize workout") { go("Train") }
            VStack(alignment:.leading,spacing:3) {
                text(active.name,17,.bold)
                TimelineView(.periodic(from:active.started,by:1)) { context in
                    text(clock(Int(context.date.timeIntervalSince(active.started))),13,.medium,muted)
                }
            }
            Spacer()
            Button { go("Finish") } label: {
                text("Finish",14,.bold).padding(.horizontal,18).frame(height:42).background(surface).clipShape(Capsule())
            }
        }
        HStack(spacing:4) {
            ForEach(active.lifts.indices,id:\.self) { i in
                Capsule().fill(i == active.position ? red : active.entries(active.lifts[i]).isEmpty ? surface : ink).frame(height:5)
            }
        }
    }
    var liftHeader: some View {
        Button { showGuide(id) } label: {
            HStack(spacing:10) {
                VStack(alignment:.leading,spacing:11) {
                    caption("Exercise \(active.position+1) of \(active.lifts.count)")
                    title(lift.name,41)
                    text(lift.equipment + "  ·  " + lift.muscle,14,.medium,muted)
                    HStack(spacing:6) {
                        symbol("trophy",ink,15)
                        text(book.best(id).map { "Best  " + book.weight($0) } ?? "Target  8–12 reps",14,.semibold)
                    }
                    if let note = book.notes[id], !note.isEmpty { text(note,13,.medium,muted).lineLimit(2) }
                }.frame(maxWidth:.infinity,alignment:.leading)
                if !lift.cues.isEmpty {
                    ZStack(alignment:.bottom) {
                        Still(id:id).frame(width:124,height:124)
                        HStack(spacing:6) {
                            symbol("play.fill",.white,12)
                            text("How to",13,.bold,.white)
                        }.padding(.horizontal,14).padding(.vertical,8).background(Color.black).clipShape(Capsule()).padding(.bottom,8)
                    }.frame(width:124,height:124).clipShape(RoundedRectangle(cornerRadius:17))
                } else { symbol("note.text") }
            }.contentShape(Rectangle())
        }
    }
    var setTable: some View {
        VStack(spacing:3) {
            HStack(spacing:0) {
                caption("Set").frame(width:47)
                caption("Last time").frame(maxWidth:.infinity)
                caption("Today").frame(maxWidth:.infinity)
                Color.clear.frame(width:43,height:1)
            }.padding(.bottom,6)
            ForEach(0..<max(3,entries.count+(editing < 0 ? 1 : 0)),id:\.self) { i in
                setLine(i)
            }
        }
    }
    func setLine(_ i:Int) -> some View {
        let focused = editing < 0 ? i == entries.count : i == editing
        let history = book.previous(id)
        let prior = history.indices.contains(i) ? book.label(history[i]) : "—"
        let logged = entries.indices.contains(i)
        let today = focused ? book.label(draft) : logged ? book.label(entries[i]) : "—"
        return Button {
            if logged { editing = i; draft = entries[i] }
            else if i == entries.count { resetDraft() }
        } label: {
            HStack(spacing:0) {
                text(String(i+1),16,.bold).frame(width:47)
                text(prior,14,.medium,muted).lineLimit(1).minimumScaleFactor(0.65).frame(maxWidth:.infinity)
                text(today,15,.bold).lineLimit(1).minimumScaleFactor(0.6).frame(maxWidth:.infinity)
                symbol(focused ? "record.circle" : logged ? "checkmark.circle.fill" : "circle",focused ? red : logged ? ink : muted,19).frame(width:43)
            }.frame(height:45).background(focused ? tint : Color.clear).cornerRadius(11).contentShape(Rectangle())
        }.disabled(!logged && !focused && i != entries.count)
    }
    @ViewBuilder var adjusters: some View {
        HStack(spacing:10) {
            counter(true)
            counter(false)
        }
        if lift.dumbbell { text("Use the weight of one dumbbell.",13,.medium,muted) }
        else if book.history.isEmpty && active.count == 0 { text("Tap a number to enter your weight or reps.",13,.medium,muted) }
    }
    func counter(_ weight:Bool) -> some View {
        let label = weight ? "Weight" : "Reps"
        let shown = weight ? book.show(draft.pounds) : String(draft.reps)
        return VStack(spacing:12) {
            text(weight ? "Weight (\(book.unit))" : label,14,.semibold,muted)
            HStack(spacing:0) {
                adjust(weight,-1)
                Button {
                    field = label
                    value = ""
                    go("Adjust")
                } label: {
                    text(shown,37,.bold).lineLimit(1).minimumScaleFactor(0.36).frame(maxWidth:.infinity,minHeight:48)
                }.accessibilityLabel("Enter "+label+" "+shown)
                adjust(weight,1)
            }
        }.padding(.vertical,14).padding(.horizontal,5).frame(maxWidth:.infinity).background(surface).cornerRadius(15)
    }
    func adjust(_ weight:Bool,_ sign:Int) -> some View {
        Button {
            if weight {
                let increment = book.kg ? 2.5 : 5.0
                draft.pounds = min(9999,max(0,draft.pounds*book.scale+Double(sign)*increment))/book.scale
            } else { draft.reps = min(999,max(1,draft.reps+sign)) }
        } label: {
            symbol(sign < 0 ? "minus" : "plus",ink,17).frame(width:41,height:41).background(raised).clipShape(Circle()).frame(width:44,height:44)
        }.accessibilityLabel((sign < 0 ? "Decrease " : "Increase ") + (weight ? "weight" : "reps"))
    }
    @ViewBuilder var keypad: some View {
        let isWeight = field == "Weight"
        header(isWeight ? "Weight (\(book.unit))" : field) { go("Workout") }
        text(value.isEmpty ? (isWeight ? book.show(draft.pounds) : String(draft.reps)) : value,54,.bold,value.isEmpty ? muted : ink)
            .frame(maxWidth:.infinity,minHeight:90)
        ForEach(0..<4,id:\.self) { row in
            HStack {
                ForEach(0..<3,id:\.self) { col in
                    keyButton(["1","2","3","4","5","6","7","8","9",isWeight ? "." : "","0","⌫"][row*3+col])
                }
            }
        }
        if !error.isEmpty { text(error,14,.medium,red) }
        primary("Done","checkmark") {
            if value.isEmpty { go("Workout") }
            else if isWeight, let v = Double(value), v >= 0 && v <= 9999 { draft.pounds = v / book.scale; go("Workout") }
            else if !isWeight, let v = Int(value), (1...999).contains(v) { draft.reps = v; go("Workout") }
            else { error = isWeight ? "Enter a weight from 0 to 9,999." : "Enter 1 to 999 reps." }
        }
    }
    func keyButton(_ key:String) -> some View {
        Button {
            error = ""
            if key == "⌫" { if !value.isEmpty { value.removeLast() } }
            else if key == "." { if !value.contains(".") { value += value.isEmpty ? "0." : "." } }
            else if value.count < 7 {
                if let dot = value.firstIndex(of:"."), value.distance(from:dot,to:value.endIndex) > 2 { return }
                value += key
            }
        } label: {
            text(key,25,.semibold).frame(maxWidth:.infinity,minHeight:61).background(key.isEmpty ? Color.clear : surface).cornerRadius(14)
        }.disabled(key.isEmpty)
    }
    var restInfo: some View {
        TimelineView(.periodic(from:Date(),by:1)) { context in
            let remaining = Int(ceil((active.restUntil ?? context.date).timeIntervalSince(context.date)))
            HStack {
                symbol("timer",muted,18)
                text(remaining > 0 ? "Rest" : active.restUntil == nil ? "Auto rest" : "Ready",15,.semibold,muted)
                Spacer()
                if remaining > 0 {
                    text(clock(remaining),20,.bold)
                    Button { book.active?.restUntil = nil } label: { text("Skip",15,.bold,red).frame(minWidth:55,minHeight:44) }
                } else {
                    text(book.rest == 0 ? "Off" : clock(book.rest),15,.bold)
                }
            }.frame(minHeight:36)
        }
    }
    @ViewBuilder var workoutList: some View {
        rule
        if active.position+1 < active.lifts.count {
            Button { select(active.position+1) } label: {
                HStack {
                    caption("Up next")
                    text(book.lift(active.lifts[active.position+1]).name,16,.bold)
                    Spacer()
                    symbol("chevron.right",muted,14)
                }.frame(minHeight:44).contentShape(Rectangle())
            }
        }
        HStack {
            text("Exercises",20,.bold)
            Spacer()
            circle("plus","Add exercise") { choose(true) }
        }
        ForEach(active.lifts.indices,id:\.self) { i in
            liftRow(active.lifts[i],setCount(active.entries(active.lifts[i]).count)) { select(i) }
        }
        Button { go("Discard") } label: { text("Discard workout",15,.bold,red).frame(maxWidth:.infinity,minHeight:48) }
    }
}
