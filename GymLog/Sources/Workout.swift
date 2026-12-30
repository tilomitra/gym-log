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
        book.active?.startRest(0,at:Date())
        showAllSets = false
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
        let newSet = !entries.indices.contains(editing)
        if !newSet {
            current.sets[id]?[editing] = draft
        } else {
            current.sets[id,default:[]].append(draft)
            current.startRest(book.rest,at:Date())
        }
        book.active = current
        resetDraft()
        if newSet {
            showAllSets = false
            if book.rest > 0 {
                #if os(iOS)
                withAnimation(reduceMotion ? nil : .easeOut(duration:0.45)) { go("Rest") }
                #else
                go("Rest")
                #endif
            }
            else if let next = current.nextPosition, next != current.position { select(next) }
        }
        #if os(iOS)
        UIImpactFeedbackGenerator(style:.medium).impactOccurred()
        #endif
    }
    func removeSet() {
        guard entries.indices.contains(editing) else { return }
        book.active?.sets[id]?.remove(at:editing)
        book.active?.startRest(0,at:Date())
        resetDraft()
    }
    func showGuide(_ key:String) {
        back = page
        guideID = key
        #if os(iOS)
        paused = reduceMotion
        #else
        paused = false
        #endif
        note = book.notes[key] ?? ""
        go("Guide")
    }
    func choose(_ add:Bool) {
        choosingNext = page == "Rest"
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
            switchLift(i)
        } else {
            book.active?.lifts.append(key)
            switchLift(active.lifts.count-1)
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
        ForEach(book.all.filter { $0.matches(search) },id:\.id) { item in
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
                        .background(Still(id:item.id))
                    #else
                    Motion(id:item.id,paused:paused).frame(width:278,height:278)
                    #endif
                    HStack {
                        symbol(paused ? "play.fill" : "pause.fill",.white,14)
                        text(paused ? "Play" : "Pause",14,.semibold,.white)
                    }.padding(12).background(Color.black).clipShape(Capsule()).padding(14)
                }.background(photo).clipShape(RoundedRectangle(cornerRadius:20)).frame(maxWidth:.infinity)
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
            #if os(iOS)
            .onChange(of:note) { _, updated in book.notes[guideID] = updated }
            #else
            .onChange(of:note) { updated in book.notes[guideID] = updated }
            #endif
        primary(back == "Rest" ? "Back to rest" : back == "Workout" ? "Back to workout" : "Back to training") { go(back) }
    }
    func resume() {
        if active.resting { go("Rest") }
        else { select(active.position) }
    }
    func switchLift(_ index: Int) {
        if choosingNext && active.resting && (page == "Select" || page == "Exercises") {
            book.active?.restTarget = index
            go("Rest")
        } else { select(index) }
    }
    func exerciseList() {
        planBack = page
        choosingNext = page == "Rest"
        go("Exercises")
    }
    func finishPrompt() {
        finishBack = page
        go("Finish")
    }
    @ViewBuilder var workoutList: some View {
        header("Exercises") { go(planBack) }
        ForEach(active.lifts.indices,id:\.self) { i in
            liftRow(active.lifts[i],setCount(active.entries(active.lifts[i]).count)) { switchLift(i) }
        }
        primary("Add exercise","plus") {
            choose(true)
            choosingNext = planBack == "Rest"
        }
        Button { finishPrompt() } label: { text("Finish workout",16,.bold).frame(maxWidth:.infinity,minHeight:46) }
    }
    var workoutHeader: some View {
        VStack(spacing:12) {
            HStack(spacing:10) {
                circle("chevron.down","Minimize workout") { go("Train") }
                Button { exerciseList() } label: {
                    text(active.name,16,.bold).lineLimit(1).minimumScaleFactor(0.7).frame(minHeight:44)
                }
                Spacer(minLength:0)
                Circle().fill(accent).frame(width:7,height:7)
                TimelineView(.periodic(from:active.started,by:1)) { context in
                    text(clock(Int(context.date.timeIntervalSince(active.started))),14,.semibold,muted)
                }
                Spacer(minLength:0)
                Button { finishPrompt() } label: {
                    text("Finish",14,.bold).padding(.horizontal,17).frame(height:44).background(control).clipShape(Capsule())
                }
            }
            HStack(spacing:4) {
                ForEach(active.lifts.indices,id:\.self) { i in
                    Capsule().fill(i == active.position ? red : active.entries(active.lifts[i]).isEmpty ? control : ink).frame(height:4)
                }
            }
        }
    }
    @ViewBuilder var demonstration: some View {
        #if os(iOS)
        if reduceMotion { Still(id:id) }
        else { Motion(id:id,paused:false).background(Still(id:id)) }
        #else
        Motion(id:id,paused:false)
        #endif
    }
    func logger(_ height: CGFloat) -> some View {
        let size = min(270,max(112,height - 553))
        return VStack(spacing:0) {
            workoutHeader.padding(.bottom,16)
            HStack {
                title(lift.name,39)
                Spacer()
                circle(swap,"Switch exercise") { exerciseList() }
            }
            Button { showGuide(id) } label: {
                VStack(alignment:.leading,spacing:0) {
                    HStack(spacing:8) {
                        symbol("slider.horizontal.3",muted,14)
                        let setup = book.notes[id] ?? ""
                        text(setup.isEmpty ? (lift.equipment == "Dumbbell" ? "Per hand" : "Add setup") : setup,14,.medium,muted).lineLimit(1)
                        text("·  8–12 reps",14,.medium,muted)
                    }.padding(.vertical,6)
                    ZStack(alignment:.bottomTrailing) {
                        if !lift.cues.isEmpty {
                            demonstration.frame(width:size,height:size).frame(maxWidth:.infinity)
                        } else {
                            symbol("dumbbell.fill",muted,60).frame(maxWidth:.infinity,minHeight:size)
                        }
                        symbol("arrow.up.left.and.arrow.down.right",ink,17).frame(width:44,height:44)
                            .background(control).clipShape(Circle()).padding(.bottom,9)
                    }
                }.contentShape(Rectangle())
            }.accessibilityLabel("Exercise guide and setup for " + lift.name)
            setPanel
        }
        .background(LinearGradient(gradient:Gradient(colors:[base,photo,photo]),startPoint:.top,endPoint:.center).padding(.horizontal,-20))
    }
    var setPanel: some View {
        let start = showAllSets ? 0 : max(0,entries.count-2)
        let last = book.previous(id)
        let index = editing >= 0 ? editing : entries.count
        let prior = last.indices.contains(index) ? last[index] : last.last
        return VStack(spacing:14) {
            if start > 0 || showAllSets {
                Button { showAllSets.toggle() } label: { text(showAllSets ? "Show latest" : "Show earlier sets",14,.bold,muted).frame(minHeight:44) }
            }
            ForEach(Array(stride(from:start,to:max(3,entries.count+1),by:3)),id:\.self) { row in
                HStack(spacing:8) {
                    ForEach(row..<(row+3),id:\.self) { i in setChip(i) }
                }
            }
            HStack(spacing:6) {
                counter(true)
                Rectangle().fill(edge).frame(width:1,height:84)
                counter(false)
            }
            if editing >= 0 {
                HStack {
                    Button { resetDraft() } label: { text("Cancel edit",15,.bold).frame(height:44) }
                    Spacer()
                    Button { removeSet() } label: { text("Delete set",15,.bold,red).frame(height:44) }
                }
            } else if let prior = prior {
                HStack(spacing:10) {
                    symbol("clock.arrow.circlepath",muted,15)
                    text("Last time",14,.medium,muted)
                    text(book.label(prior),14,.bold)
                    Button { draft = prior } label: {
                        text("Match",14,.bold).padding(.horizontal,16).frame(height:36).background(control).clipShape(Capsule()).frame(height:44).contentShape(Rectangle())
                    }
                }.frame(minHeight:44)
            } else {
                text(lift.weightHint,14,.medium,muted).frame(minHeight:44)
            }
            primary(editing < 0 ? "Log set \(entries.count+1)" : "Save set \(editing+1)","checkmark") { logSet() }
            HStack {
                symbol("timer",muted,14)
                text("Auto rest · " + (book.rest == 0 ? "Off" : clock(book.rest)),13,.semibold,muted)
            }
        }.padding(.top,18).padding(.horizontal,20).padding(.bottom,8)
            .background(base.cornerRadius(24).background(base.padding(.top,26))).padding(.horizontal,-20)
    }
    func setChip(_ i:Int) -> some View {
        let focus = i == (editing >= 0 ? editing : entries.count)
        let logged = entries.indices.contains(i)
        let label = logged ? book.show(entries[i].pounds) + " × " + String(entries[i].reps) : focus ? "Current" : "—"
        return Button {
            if logged { editing = i; draft = entries[i] }
            else { resetDraft() }
        } label: {
            VStack(spacing:5) {
                text((logged ? "✓  " : "") + "SET \(i+1)",11,.bold,focus ? red : muted).tracking(0.8)
                text(label,15,.bold,focus ? red : ink).lineLimit(1).minimumScaleFactor(0.6)
            }.frame(maxWidth:.infinity,minHeight:58).background(focus ? tint : surface).cornerRadius(14)
                .overlay(RoundedRectangle(cornerRadius:14).stroke(focus ? red : Color.clear,lineWidth:1.4))
        }.disabled(i > entries.count)
    }
    func counter(_ weight: Bool) -> some View {
        let label = weight ? "Weight" : "Reps"
        let shown = weight ? book.show(draft.pounds) : String(draft.reps)
        return VStack(spacing:0) {
            caption(weight ? "Weight (\(book.unit))" : label)
            HStack(spacing:0) {
                adjust(weight,-1)
                Button {
                    field = label
                    value = ""
                    go("Adjust")
                } label: {
                    title(shown,63).frame(maxWidth:.infinity,minHeight:80).minimumScaleFactor(0.25)
                }.accessibilityLabel("Enter "+label+" "+shown)
                adjust(weight,1)
            }
        }.frame(maxWidth:.infinity)
    }
    func adjust(_ weight:Bool,_ sign:Int) -> some View {
        Button {
            if weight {
                let increment = book.kg ? 2.5 : 5.0
                draft.pounds = min(9999,max(0,draft.pounds*book.scale+Double(sign)*increment))/book.scale
            } else { draft.reps = min(999,max(1,draft.reps+sign)) }
        } label: {
            symbol(sign < 0 ? "minus" : "plus",ink,17).frame(width:40,height:40).background(control).clipShape(Circle()).frame(width:44,height:44)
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
}
