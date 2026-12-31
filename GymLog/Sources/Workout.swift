import SwiftUI
import Foundation
#if os(iOS)
import UIKit
#endif

extension GymLog {
    func begin() {
        guard !plan.items.isEmpty, book.active == nil else { return }
        book.active = Workout(name:plan.focus == "Open" ? "Open" : plan.title,lifts:plan.lifts)
        select(0)
    }
    func select(_ index:Int) {
        guard active.lifts.indices.contains(index) else { return }
        book.active?.position = index
        book.active?.startRest(0,at:Date())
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
            if book.rest > 0 {
                go("Rest")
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
        } else if root == "Details" {
            addPastSet(key)
            go("Details")
        } else if book.active == nil {
            place(key)
        } else if let i = active.lifts.firstIndex(of:key) {
            switchLift(i)
        } else {
            book.active?.lifts.append(key)
            switchLift(active.lifts.count-1)
        }
    }
    func addCustom() {
        let clean = String(name.trimmingCharacters(in:.whitespacesAndNewlines).prefix(50))
        if clean.isEmpty { error = "Enter a name to add an exercise." }
        else if let item = book.all.first(where:{ $0.name.lowercased() == clean.lowercased() }) { pick(item.id) }
        else {
            let key = "custom" + String(book.custom.count)
            book.custom.append(Lift(key,clean,"Other"))
            pick(key)
        }
    }
    @ViewBuilder var picker: some View {
        header(adding ? "Add exercise" : "Choose exercise") { go(back) }
        #if !os(iOS)
        TextField("Find an exercise",text:$search).padding(14).background(surface).cornerRadius(20)
        #endif
        VStack(spacing:4) {
            ForEach(book.all.filter { $0.matches(search) && !(adding && inPastWorkout($0.id)) },id:\.id) { item in
                liftRow(item.id,item.equipment + " · " + item.muscle) { pick(item.id) }
            }
        }
        if adding {
            VStack(alignment:.leading,spacing:8) {
                text("Not in the list?",15,.regular,muted)
                HStack {
                    TextField("Custom exercise name",text:$name).onSubmit { addCustom() }
                    circle("plus","Add custom exercise",filled:true) { addCustom() }
                }.padding(.leading,18).padding(6).background(surface).clipShape(Capsule())
                if !error.isEmpty { text(error,14,.regular,red) }
            }
        }
    }
    @ViewBuilder var guide: some View {
        let item = book.lift(guideID)
        header(item.name) { go(back) }
        if !item.cues.isEmpty {
            Button { paused.toggle() } label: {
                ZStack(alignment:.bottomTrailing) {
                    #if os(iOS)
                    Motion(id:item.id,paused:paused).aspectRatio(1,contentMode:.fit)
                        .background(Still(id:item.id))
                    #else
                    Motion(id:item.id,paused:paused).frame(width:278,height:278)
                    #endif
                    #if os(iOS)
                    symbol(paused ? "play.fill" : "pause.fill").contentTransition(.symbolEffect(.replace))
                        .frame(width:44,height:44).glassEffect(.regular.interactive(),in:.circle)
                    #else
                    symbol(paused ? "play.fill" : "pause.fill").frame(width:44,height:44).background(surface).clipShape(Circle())
                    #endif
                }.frame(maxWidth:.infinity)
            }.accessibilityLabel(paused ? "Play demonstration" : "Pause demonstration")
            VStack(alignment:.leading,spacing:14) {
                ForEach(item.cues.indices,id:\.self) { i in
                    HStack(alignment:.firstTextBaseline,spacing:14) {
                        text(String(i+1),16,.regular,muted)
                        text(item.cues[i],16).lineSpacing(3).fixedSize(horizontal:false,vertical:true)
                    }
                }
            }
        }
        VStack(alignment:.leading,spacing:8) {
            text("My setup",15,.regular,muted)
            TextField("Seat, grip or other notes",text:$note).padding(16).background(surface).clipShape(Capsule())
                #if os(iOS)
                .onChange(of:note) { _, updated in book.notes[guideID] = updated }
                #else
                .onChange(of:note) { updated in book.notes[guideID] = updated }
                #endif
        }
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
        VStack(spacing:4) {
            ForEach(active.lifts.indices,id:\.self) { i in
                liftRow(active.lifts[i],setCount(active.entries(active.lifts[i]).count)) { switchLift(i) }
            }
        }
        primary("Add exercise") {
            choose(true)
            choosingNext = planBack == "Rest"
        }
    }
    @ViewBuilder var demonstration: some View {
        #if os(iOS)
        if reduceMotion { Still(id:id) }
        else { Motion(id:id,paused:isModal(page)).background(Still(id:id)) }
        #else
        Motion(id:id,paused:false)
        #endif
    }
    // Everything fits on one screen. The demonstration takes whatever height is left over.
    func logger(_ height: CGFloat, _ width: CGFloat) -> some View {
        let size = max(120,min(width-40,height-412))
        let setup = book.notes[id] ?? ""
        return VStack(spacing:18) {
            Button { showGuide(id) } label: {
                Group {
                    if lift.cues.isEmpty { symbol("dumbbell.fill",muted,60) }
                    else { demonstration }
                }.frame(width:size,height:size).frame(maxWidth:.infinity,maxHeight:.infinity).contentShape(Rectangle())
            }.accessibilityLabel("Demonstration and setup for " + lift.name)
            HStack(alignment:.center) {
                VStack(alignment:.leading,spacing:3) {
                    text(lift.name,28,.medium).tracking(-0.4).lineLimit(1).minimumScaleFactor(0.6)
                    priorLine
                    if !setup.isEmpty { text(setup,15,.regular,muted).lineLimit(1) }
                }
                Spacer()
                circle(swap,"Switch exercise") { exerciseList() }
            }
            setBars(width-40)
            VStack(spacing:8) {
                counter(true)
                counter(false)
            }.padding(14).background(surface).clipShape(RoundedRectangle(cornerRadius:32,style:.continuous))
            if editing >= 0 {
                HStack(spacing:8) {
                    quiet("Cancel") { withAnimation(spring) { resetDraft() } }
                    quiet("Delete set",red) { withAnimation(spring) { removeSet() } }
                }
            }
            primary(editing < 0 ? "Log set \(entries.count+1)" : "Save set \(editing+1)") { logSet() }
        }.padding(.bottom,12).frame(minHeight:max(height,0))
    }
    @ViewBuilder var priorLine: some View {
        let last = book.previous(id)
        let index = editing >= 0 ? editing : entries.count
        if let prior = last.indices.contains(index) ? last[index] : last.last {
            HStack(spacing:8) {
                text("Last time " + book.label(prior),15,.regular,muted)
                if editing < 0 && prior != draft {
                    Button { withAnimation(spring) { draft = prior } } label: {
                        text("Match",15,.medium).padding(.vertical,10).contentShape(Rectangle())
                    }.padding(.vertical,-10)
                }
            }
        } else { text(lift.weightHint,15,.regular,muted) }
    }
    func setBars(_ width: CGFloat) -> some View {
        let count = max(3,entries.count+1)
        let slot = max(74,(width-10*CGFloat(count-1))/CGFloat(count))
        let bars = HStack(spacing:10) {
            ForEach(0..<count,id:\.self) { i in setBar(i).frame(width:slot) }
        }
        return Group {
            #if os(iOS)
            ScrollView(.horizontal) { bars }.scrollIndicators(.hidden).defaultScrollAnchor(count > 4 ? .trailing : .leading)
                .scrollBounceBehavior(.basedOnSize,axes:.horizontal).scrollClipDisabled()
            #else
            ScrollView(.horizontal,showsIndicators:false) { bars }
            #endif
        }
    }
    func setBar(_ i:Int) -> some View {
        let focus = i == (editing >= 0 ? editing : entries.count)
        let logged = entries.indices.contains(i)
        let record = book.isRecord(id,i,in:entries)
        let color = record ? red : logged || focus ? ink : muted
        return Button {
            withAnimation(spring) {
                if logged { editing = i; draft = entries[i] }
                else { resetDraft() }
            }
        } label: {
            VStack(alignment:.leading,spacing:8) {
                GeometryReader { g in
                    ZStack(alignment:.leading) {
                        Capsule().fill(edge)
                        Capsule().fill(record ? red : ink).frame(width:g.size.width*(logged ? 1 : focus ? 0.14 : 0))
                    }
                }.frame(height:4)
                text(logged ? book.show(entries[i].pounds) + " × " + String(entries[i].reps) : "Set \(i+1)",15,focus && logged ? .medium : .regular,color)
                    .lineLimit(1).minimumScaleFactor(0.6)
            }.frame(minHeight:44,alignment:.center).contentShape(Rectangle())
        }.disabled(i > entries.count)
            .accessibilityLabel("Set \(i+1)" + (logged ? ", " + book.label(entries[i]) + (record ? ", new max weight" : "") + ", edit" : focus ? ", current" : ""))
    }
    func counter(_ weight: Bool) -> some View {
        let label = weight ? "Weight" : "Reps"
        let shown = weight ? book.show(working.pounds) : String(working.reps)
        return HStack {
            adjust(weight,-1)
            Button {
                field = label
                value = ""
                go("Adjust")
            } label: {
                HStack(alignment:.firstTextBaseline,spacing:7) {
                    figure(shown,46)
                    text(weight ? book.unit : working.reps == 1 ? "rep" : "reps",16,.regular,muted)
                }.frame(maxWidth:.infinity).frame(height:52).contentShape(Rectangle())
            }.accessibilityLabel("Enter "+label.lowercased()+", "+shown)
            adjust(weight,1)
        }
    }
    func adjust(_ weight:Bool,_ sign:Int) -> some View {
        circle(sign < 0 ? "minus" : "plus",(sign < 0 ? "Decrease " : "Increase ") + (weight ? "weight" : "reps"),filled:true) {
            withAnimation(spring) {
                if weight {
                    let increment = book.kg ? 2.5 : 5.0
                    working.pounds = min(9999,max(0,working.pounds*book.scale+Double(sign)*increment))/book.scale
                } else { working.reps = min(999,max(1,working.reps+sign)) }
            }
        }
    }
    @ViewBuilder var keypad: some View {
        let isWeight = field == "Weight"
        header(isWeight ? "Weight (\(book.unit))" : field) { go(root) }
        text(value.isEmpty ? (isWeight ? book.show(working.pounds) : String(working.reps)) : value,54,.regular,value.isEmpty ? muted : ink)
            .frame(maxWidth:.infinity,minHeight:64)
        VStack(spacing:8) { ForEach(0..<4,id:\.self) { row in
            HStack(spacing:8) {
                ForEach(0..<3,id:\.self) { col in
                    keyButton(["1","2","3","4","5","6","7","8","9",isWeight ? "." : "","0","⌫"][row*3+col])
                }
            }
        } }
        if !error.isEmpty { text(error,14,.regular,red) }
        primary("Done") {
            if value.isEmpty { go(root) }
            else if isWeight, let v = Double(value), v >= 0 && v <= 9999 { working.pounds = v / book.scale; go(root) }
            else if !isWeight, let v = Int(value), (1...999).contains(v) { working.reps = v; go(root) }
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
            text(key,24).frame(maxWidth:.infinity,minHeight:56).background(key.isEmpty ? Color.clear : surface).clipShape(Capsule())
        }.disabled(key.isEmpty)
    }
}
