import SwiftUI
import Foundation

// Building a workout before it starts: focus, length, shuffle, swap and muscles.
extension GymLog {
    // Replaces the plan, for example after a workout changes what the body needs next.
    func suggest() {
        plan = book.suggestedPlan
        planNote = ""
        openRow = ""
    }
    func chooseFocus(_ focus: String) {
        if focus == "Muscles" {
            // Start from the groups without sets this week.
            let counts = book.coverage(date)
            picked = plan.focus == focus ? plan.muscles : muscleGroups.filter { counts[$0] == nil }
            if picked.count == muscleGroups.count { picked = [] }
            go("Muscles")
            return
        }
        change(to:book.plan(focus))
    }
    func change(to next: Plan) {
        withAnimation(spring) {
            plan = next
            planNote = ""
            openRow = ""
        }
    }
    func shufflePlan() {
        if let next = book.shuffled(plan) { change(to:next) }
        else { withAnimation(spring) { planNote = "Every exercise that fits is already here." } }
    }
    func swapLift(_ key: String) {
        guard let i = plan.lifts.firstIndex(of:key) else { return }
        swapping = i
        back = "Train"
        go("Swap")
    }
    // Used by the swap sheet, and by Add exercise while no workout is in progress.
    func place(_ key: String) {
        var next = plan
        if let i = swapping, next.items.indices.contains(i) {
            next.items[i].id = key
            next.items[i].mine = true
        } else if !next.lifts.contains(key) {
            next.items.append(Planned(id:key,mine:true))
        }
        change(to:next)
        go("Train")
    }
    func addToPlan() {
        swapping = nil
        choose(true)
    }

    // MARK: Focus

    var focusBar: some View {
        ScrollViewReader { reader in
            ScrollView(.horizontal,showsIndicators:false) {
                HStack(spacing:6) {
                    ForEach(focuses,id:\.self) { focus in focusChip(focus).id(focus) }
                }
            }
            #if os(iOS)
            .scrollClipDisabled()
            .onChange(of:plan.focus) { withAnimation(spring) { reader.scrollTo(plan.focus) } }
            #else
            .onChange(of:plan.focus) { focus in reader.scrollTo(focus) }
            #endif
            .onAppear { reader.scrollTo(plan.focus) }
        }
    }
    func focusChip(_ focus: String) -> some View {
        let on = plan.focus == focus
        return Button { chooseFocus(focus) } label: {
            text(focus,15,.medium,on ? base : ink)
                .padding(.horizontal,12).frame(height:44)
                .background(on ? ink : Color.clear).clipShape(Capsule())
                .overlay(Capsule().stroke(on ? Color.clear : edge,lineWidth:1))
                .contentShape(Capsule())
        }.accessibilityAddTraits(on ? .isSelected : [])
    }
    var planReason: String {
        if !planNote.isEmpty { return planNote }
        switch plan.focus {
        case "Open": return plan.items.isEmpty ? "Choose your own exercises." : exerciseCount(plan.items.count)
        case "Muscles": return "Built from the muscles you picked."
        default: return (plan.focus == book.suggestedFocus ? "Suggested. " : "") + book.status(plan.focus,date)
        }
    }
    func exerciseCount(_ count: Int) -> String { String(count) + (count == 1 ? " exercise" : " exercises") }

    // MARK: Panel

    @ViewBuilder var planPanel: some View {
        if let first = plan.lifts.first {
            equipmentIcon(book.lift(first),full:true).frame(height:150).frame(maxWidth:.infinity)
                .id(first).transition(.scale(scale:0.92).combined(with:.opacity))
        }
        VStack(spacing:3) {
            text(plan.title,22,.medium)
            text(planReason,15,.regular,muted).multilineTextAlignment(.center)
        }
        if plan.focus != "Open" { lengthStepper }
        HStack(spacing:8) {
            primary(plan.items.isEmpty ? "Add exercise" : "Start workout") {
                #if os(iOS)
                zoomSource = "panel"
                #endif
                if plan.items.isEmpty { addToPlan() } else { begin() }
            }
            if plan.focus != "Open" {
                circle("shuffle","Shuffle exercises",filled:true,size:56) { shufflePlan() }
            }
        }
    }
    var lengthStepper: some View {
        let less = book.shorter(plan)
        let more = book.longer(plan)
        let count = plan.items.count
        return HStack {
            circle("minus","Shorter workout",filled:true) { if let less { change(to:less) } }
                .disabled(less == nil).opacity(less == nil ? 0.35 : 1)
            Spacer(minLength:8)
            text("\(book.minutes(count)) min · " + exerciseCount(count),17).lineLimit(1).minimumScaleFactor(0.8)
            Spacer(minLength:8)
            circle("plus","Longer workout",filled:true) { if let more { change(to:more) } }
                .disabled(more == nil).opacity(more == nil ? 0.35 : 1)
        }
    }

    // MARK: List

    var planList: some View {
        VStack(alignment:.leading,spacing:4) {
            ForEach(plan.lifts,id:\.self) { key in
                cueRow(key,book.lift(key).equipment + " · 3 × 8–12",swappable:true)
            }
            if !plan.items.isEmpty {
                Button { addToPlan() } label: {
                    HStack(spacing:16) {
                        symbol("plus").frame(width:60,height:60)
                        text("Add exercise",17)
                    }.frame(maxWidth:.infinity,alignment:.leading).contentShape(Rectangle())
                }
            }
        }
    }

    // MARK: Swap

    var swapped: Lift? { swapping.flatMap { plan.items.indices.contains($0) ? book.lift(plan.items[$0].id) : nil } }
    @ViewBuilder var swapView: some View {
        if let item = swapped {
            let free = book.all.filter { !plan.lifts.contains($0.id) }
            let same = free.filter { $0.muscle == item.muscle }
            let fits = book.fitting(plan).map { book.lift($0) }.filter { $0.muscle != item.muscle }
            let taken = Set((same + fits).map { $0.id })
            header("Swap exercise") { go("Train") }
            text("Instead of " + item.name,15,.regular,muted)
            swapSection("Same muscle",same)
            swapSection("Also fits this workout",fits)
            swapSection("Other exercises",free.filter { !taken.contains($0.id) })
            quiet("Remove from workout",red) {
                var next = plan
                if let i = swapping, next.items.indices.contains(i) { next.items.remove(at:i) }
                change(to:next)
                go("Train")
            }
        }
    }
    @ViewBuilder func swapSection(_ title: String, _ items: [Lift]) -> some View {
        if !items.isEmpty {
            VStack(alignment:.leading,spacing:4) {
                text(title,17,.medium)
                ForEach(items,id:\.id) { item in
                    let last = book.previous(item.id).first.map { "Last time " + book.label($0) }
                    liftRow(item.id,item.equipment + " · " + (last ?? item.muscle)) { place(item.id) }
                }
            }
        }
    }

    // MARK: Muscles

    @ViewBuilder var musclePicker: some View {
        let counts = book.coverage(date)
        header("Pick muscles") { go("Train") }
        VStack(spacing:0) {
            ForEach(muscleGroups,id:\.self) { group in
                let on = picked.contains(group)
                Button {
                    withAnimation(spring) {
                        if on { picked.removeAll { $0 == group } } else { picked.append(group) }
                    }
                } label: {
                    HStack {
                        VStack(alignment:.leading,spacing:2) {
                            text(group,17)
                            text((counts[group].map { setCount($0) } ?? "No sets") + " this week",15,.regular,muted)
                        }
                        Spacer()
                        ZStack {
                            Circle().fill(on ? ink : Color.clear)
                            Circle().stroke(on ? ink : muted,lineWidth:1.5)
                            if on { symbol("checkmark",base,13) }
                        }.frame(width:28,height:28)
                    }.frame(minHeight:72).contentShape(Rectangle())
                }.accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        primary(picked.isEmpty ? "Pick a muscle" : "Build " + exerciseCount(planSize(picked))) {
            change(to:book.plan("Muscles",muscles:picked))
            go("Train")
        }.disabled(picked.isEmpty).opacity(picked.isEmpty ? 0.35 : 1)
    }
}
