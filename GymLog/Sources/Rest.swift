import Foundation
import SwiftUI

extension GymLog {
    func recovery(_ height: CGFloat) -> some View {
        let next = active.restTarget ?? active.nextPosition
        let record = book.isRecord(id,entries.count-1,in:entries)
        return VStack(spacing:18) {
            Spacer(minLength:0)
            timer(min(272,max(170,height-330)),record)
            HStack(spacing:8) {
                ForEach([-15,15],id:\.self) { delta in
                    Button { withAnimation(spring) { book.active?.adjustRest(delta,at:Date()) } } label: {
                        text(delta < 0 ? "−15 s" : "+15 s",16).frame(width:92,height:44).background(surface).clipShape(Capsule())
                    }
                }
            }
            HStack(spacing:10) {
                HStack(spacing:0) {
                    text(record ? "New max weight" : "Set \(entries.count) logged",15,record ? .medium : .regular,record ? red : muted)
                    if let entry = entries.last { text(" · " + book.label(entry),15,.regular,muted) }
                }.lineLimit(1).minimumScaleFactor(0.7)
                Button {
                    guard let last = entries.last else { return }
                    book.active?.sets[id]?.removeLast()
                    select(active.position)
                    draft = last
                } label: { text("Undo",15,.medium).frame(minHeight:44).contentShape(Rectangle()) }
                    .accessibilityLabel("Undo last set")
            }
            Spacer(minLength:0)
            HStack(spacing:8) {
                if let i = next, active.lifts.indices.contains(i) {
                    let key = active.lifts[i]
                    let count = active.entries(key).count
                    let target = book.suggestion(key,count)
                    Button { showGuide(key) } label: {
                        HStack(spacing:16) {
                            equipmentIcon(book.lift(key)).frame(width:60,height:60)
                            VStack(alignment:.leading,spacing:2) {
                                text(book.lift(key).name,17)
                                text((count >= 3 ? "Extra set" : "Set \(count+1)") + (target.pounds > 0 ? " · " + book.label(target) : ""),15,.regular,muted)
                            }
                            Spacer(minLength:0)
                        }.contentShape(Rectangle())
                    }.accessibilityHint("Shows the demonstration")
                } else {
                    text("All planned sets complete",17).frame(maxWidth:.infinity,minHeight:60,alignment:.leading)
                }
                circle(swap,"Change next exercise") { exerciseList() }
            }
            TimelineView(.periodic(from:Date(),by:1)) { context in
                let ready = active.secondsLeft(at:context.date) == 0
                primary(next == nil ? "Finish workout" : ready ? "Continue" : "Skip rest") {
                    if let i = next { select(i) }
                    else { finishPrompt() }
                }
            }
            if next == nil { quiet("Add another set") { select(active.position) } }
        }.padding(.bottom,12).frame(minHeight:max(height,0))
    }

    // Tap the ring to pause. It turns red when the last set was a new max weight.
    func timer(_ diameter: CGFloat, _ record: Bool) -> some View {
        TimelineView(.periodic(from:Date(),by:1)) { context in
            let seconds = active.secondsLeft(at:context.date)
            let portion = Double(seconds) / Double(max(1,active.restLength ?? book.rest))
            let paused = active.pausedRest != nil
            Button {
                withAnimation(spring) { book.active?.toggleRest(at:Date()) }
            } label: {
                ring(diameter,portion,record ? red : ink,clock(seconds),seconds == 0 ? "Ready" : paused ? "Paused" : "Rest")
            }.disabled(seconds == 0)
            .accessibilityLabel(seconds == 0 ? "Rest complete" : (paused ? "Resume rest " : "Pause rest ") + clock(seconds))
            #if os(iOS)
            .sensoryFeedback(.success,trigger:seconds == 0) { _, ready in ready }
            #endif
        }
    }
    func ring(_ diameter: CGFloat, _ portion: Double, _ color: Color, _ time: String, _ label: String) -> some View {
        ZStack {
            Circle().stroke(edge,lineWidth:5)
            Circle().trim(from:0,to:CGFloat(min(1,portion)))
                .stroke(color,style:StrokeStyle(lineWidth:5,lineCap:.round))
                .rotationEffect(.degrees(-90))
                .animation(spring,value:portion)
            VStack(spacing:2) {
                figure(time,diameter*0.27,.light).animation(spring,value:time)
                text(label,15,.regular,muted)
            }
        }.padding(3).frame(width:diameter,height:diameter).contentShape(Circle())
    }
}
