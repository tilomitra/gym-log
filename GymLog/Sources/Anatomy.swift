import SwiftUI
import Foundation

// Coordinates from the original front and rear exercise illustrations.
// Each path describes one half of the figure. Mirror it around the spine.
struct MuscleMap: View {
    let counts: [String:Int]
    let female: Bool
    let rest: Color
    let active: Color
    let edge: Color
    #if os(iOS)
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress = 0.0
    #endif

    func regions(rear: Bool) -> [(String,[CGFloat])] {
        female ? (rear ? femaleRear : femaleFront) : (rear ? rearPaths : frontPaths)
    }
    func color(_ group: String) -> Color {
        guard let count = counts[group], count > 0 else { return .clear }
        let peak = max(1,counts.filter { $0.key != "Other" }.values.max() ?? 1)
        return active.opacity(0.33 + 0.67 * Double(count)/Double(peak))
    }

    var body: some View {
        #if os(iOS)
        MuscleScan(map:self,progress:reduceMotion ? 1 : progress).frame(height:247)
            .task {
                // The first frame sets up the blurs, which can take a moment. Start the clock after it.
                try? await Task.sleep(for:.milliseconds(80))
                if !Task.isCancelled { withAnimation(.linear(duration:2.2)) { progress = 1 } }
            }
            .onDisappear { progress = 0 }
        #else
        HStack(spacing:18) {
            figure(false)
            figure(true)
        }.frame(height:247)
        #endif
    }

    func figure(_ rear: Bool) -> some View {
        let regions = regions(rear:rear)
        return GeometryReader { g in
            let scale = min(g.size.width / 155, g.size.height / 306)
            ZStack {
                ForEach(regions.indices,id:\.self) { index in
                    let path = shape(regions[index].1,g.size.width/2,scale)
                    // The tint sits on the resting gray so light work never looks darker than none.
                    path.fill(rest)
                    path.fill(color(regions[index].0))
                    path.stroke(edge,lineWidth:1)
                }
            }
        }
    }

    func shape(_ values:[CGFloat],_ center:CGFloat,_ scale:CGFloat,sides:[CGFloat] = [-1,1]) -> Path {
        Path { path in
            for sign in sides {
                func point(_ i:Int) -> CGPoint {
                    CGPoint(x:center+sign*values[i]*scale,y:values[i+1]*scale)
                }
                path.move(to:point(0))
                for i in stride(from:2,to:values.count,by:6) {
                    path.addCurve(to:point(i+4),control1:point(i),control2:point(i+2))
                }
                path.closeSubpath()
            }
        }
    }
}

#if os(iOS)
// Entrance for the muscle map. An outline traces itself, then a beam sweeps from head to
// feet, filling the figure behind it. Trained muscles flare as it passes and settle to
// their tint. At progress 1 only the plain map is drawn.
private struct MuscleScan: View, Animatable {
    let map: MuscleMap
    var progress: Double
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    // Eased 0...1 position of progress within a part of the timeline.
    func phase(_ start: Double, _ length: Double) -> Double {
        let t = min(1,max(0,(progress-start)/length))
        return t*t*(3-2*t)
    }

    var body: some View {
        Canvas { context, size in
            let width = (size.width-18)/2
            let scale = min(width/155,size.height/306)
            let figures = [(map.regions(rear:false),width/2),(map.regions(rear:true),size.width-width/2)]
            let regions = figures.flatMap { paths, center in
                paths.map { (group:$0.0,values:$0.1,center:center,path:map.shape($0.1,center,scale)) }
            }
            guard progress < 1 else {
                for region in regions { fill(region.path,region.group,in:context) }
                return
            }
            let beam = -12 + (size.height+24)*phase(0.2,0.56)

            // Light thrown by a trained muscle just after the beam crosses it. Once the beam has
            // left, the last flares fade with time instead.
            // Never quite zero, so every effect is ready before it is needed.
            let faint = 0.004
            let settle = 1-phase(0.74,0.26)
            func light(_ path: Path) -> Double {
                let t = (beam-path.boundingRect.midY)/(size.height*0.34)
                return t <= 0 || t >= 1 ? faint : min(1,t*6)*(1-t)*(1-t)*settle
            }
            context.drawLayer { glow in
                glow.addFilter(.blur(radius:9))
                for region in regions where (map.counts[region.group] ?? 0) > 0 {
                    glow.fill(region.path,with:.color(map.active.opacity(light(region.path))))
                }
            }

            var revealed = context
            revealed.clip(to:Path(CGRect(x:0,y:-20,width:size.width,height:max(0,beam+20))))
            for region in regions {
                fill(region.path,region.group,in:revealed)
                if (map.counts[region.group] ?? 0) > 0 {
                    revealed.fill(region.path,with:.color(.white.opacity(0.6*light(region.path))))
                }
            }

            // Both halves trace outward from the spine, the head first and the feet last.
            let wire = 0.85*(1-phase(0.62,0.3))
            for region in regions {
                let delay = 0.16*region.path.boundingRect.minY/size.height
                let drawn = phase(delay,0.26)
                guard drawn > 0, wire > 0 else { continue }
                for side:CGFloat in [-1,1] {
                    let half = map.shape(region.values,region.center,scale,sides:[side])
                    context.stroke(half.trimmedPath(from:0,to:drawn),with:.color(map.active.opacity(wire)),lineWidth:0.8)
                }
            }

            let power = max(faint,phase(0.18,0.08)*(1-phase(0.7,0.08)))
            var trail = context
            trail.clip(to:regions.reduce(into:Path()) { $0.addPath($1.path) })
            trail.fill(Path(CGRect(x:0,y:beam-54,width:size.width,height:54)),
                       with:.linearGradient(Gradient(colors:[map.active.opacity(0),map.active.opacity(0.55*power)]),
                                            startPoint:CGPoint(x:0,y:beam-54),endPoint:CGPoint(x:0,y:beam)))
            let line = Path(CGRect(x:0,y:beam-0.75,width:size.width,height:1.5))
            let shine = GraphicsContext.Shading.linearGradient(
                Gradient(colors:[map.active.opacity(0),map.active.opacity(power),map.active.opacity(power),map.active.opacity(0)]),
                startPoint:.zero,endPoint:CGPoint(x:size.width,y:0))
            context.drawLayer { glow in
                glow.addFilter(.blur(radius:6))
                glow.fill(Path(CGRect(x:0,y:beam-4,width:size.width,height:8)),with:shine)
            }
            context.fill(line,with:shine)
        }
    }

    func fill(_ path: Path, _ group: String, in context: GraphicsContext) {
        context.fill(path,with:.color(map.rest))
        context.fill(path,with:.color(map.color(group)))
        context.stroke(path,with:.color(map.edge),lineWidth:1)
    }
}
#endif

private let rearPaths: [(String,[CGFloat])] = [
    ("",[-0.5, 0, 10, 0, 14, 7, 13, 17, 17, 17, 14, 24, 12, 25, 11, 30, 6, 35, -0.5, 35]),
    ("",[0, 37, 4, 37, 9, 32, 10, 31, 9, 41, 14, 45, 27, 50, 17, 49, 9, 48, 0, 47]),
    ("Shoulders",[28, 50, 42, 49, 49, 60, 48, 79, 44, 73, 36, 70, 31, 69, 32, 64, 32, 56, 28, 50]),
    ("",[35, 71, 47, 76, 50, 81, 51, 96, 54, 102, 53, 109, 50, 111, 46, 99, 39, 92, 35, 71]),
    ("Arms",[33, 70, 42, 76, 46, 86, 48, 104, 39, 100, 36, 96, 34, 88, 32, 82, 32, 75, 33, 70]),
    ("",[50, 106, 54, 101, 60, 114, 62, 125, 63, 132, 65, 138, 66, 142, 64, 144, 61, 145, 59, 146, 52, 129, 44, 121, 44, 105, 46, 106, 48, 108, 50, 106]),
    ("",[59, 147, 61, 146, 65, 145, 67, 144, 72, 150, 76, 157, 73, 159, 70, 158, 69, 155, 68, 155, 67, 159, 74, 168, 69, 171, 62, 166, 59, 159, 59, 147]),
    ("Back",[1, 47, 11, 47, 19, 48, 28, 51, 21, 60, 10, 68, 1, 89]),
    ("Back",[28, 53, 34, 66, 31, 83, 26, 96, 20, 103, 14, 114, 6, 119, 4, 105, 4, 91, 10, 80, 14, 67, 24, 59, 28, 53]),
    ("",[1, 91, 7, 100, 3, 117, 8, 120, 14, 117, 22, 105, 24, 101, 24, 115, 29, 121, 29, 132, 19, 124, 11, 128, 1, 132]),
    ("Legs",[1, 134, 10, 128, 24, 127, 29, 134, 35, 141, 32, 152, 32, 156, 21, 161, 8, 161, 1, 153]),
    ("Legs",[5, 158, 17, 165, 27, 159, 32, 157, 35, 174, 32, 195, 26, 206, 20, 191, 18, 180, 18, 169, 12, 189, 15, 197, 12, 208, 5, 193, 3, 169, 5, 158]),
    ("",[13, 210, 19, 208, 23, 206, 29, 199, 28, 207, 28, 214, 27, 219, 21, 217, 17, 217, 13, 219]),
    ("Legs",[13, 220, 16, 218, 23, 218, 27, 221, 32, 236, 30, 248, 25, 264, 23, 273, 23, 281, 24, 286, 22, 290, 17, 290, 15, 287, 16, 277, 14, 267, 10, 251, 8, 239, 9, 228, 13, 220]),
    ("Legs",[18, 218, 25, 222, 23, 244, 19, 253, 11, 250, 9, 233, 13, 224]),
    ("",[16, 287, 20, 291, 24, 288, 24, 287, 26, 293, 34, 298, 33, 303, 31, 306, 19, 304, 17, 302, 13, 301, 13, 296, 16, 287]),
]

private let frontPaths: [(String,[CGFloat])] = [
    ("",[-0.5, 0, 10, 0, 14, 7, 13, 17, 17, 17, 14, 24, 12, 25, 11, 30, 6, 35, -0.5, 35]),
    ("",[0, 37, 4, 37, 9, 32, 10, 31, 9, 41, 14, 45, 27, 50, 17, 49, 9, 48, 0, 47]),
    ("Shoulders",[28, 50, 42, 49, 49, 60, 48, 79, 44, 73, 36, 70, 31, 69, 32, 64, 32, 56, 28, 50]),
    ("",[35, 71, 47, 76, 50, 81, 51, 96, 54, 102, 53, 109, 50, 111, 46, 99, 39, 92, 35, 71]),
    ("Arms",[33, 70, 42, 76, 46, 86, 48, 104, 39, 100, 36, 96, 34, 88, 32, 82, 32, 75, 33, 70]),
    ("",[50, 106, 54, 101, 60, 114, 62, 125, 63, 132, 65, 138, 66, 142, 64, 144, 61, 145, 59, 146, 52, 129, 44, 121, 44, 105, 46, 106, 48, 108, 50, 106]),
    ("",[59, 147, 61, 146, 65, 145, 67, 144, 72, 150, 76, 157, 73, 159, 70, 158, 69, 155, 68, 155, 67, 159, 74, 168, 69, 171, 62, 166, 59, 159, 59, 147]),
    ("Chest",[1, 49, 9, 49, 20, 49, 26, 51, 31, 56, 31, 65, 31, 71, 23, 79, 5, 79, 1, 74]),
    ("Core",[1, 78, 6, 79, 10, 79, 14, 77, 15, 81, 15, 86, 12, 90, 9, 92, 4, 91, 1, 90]),
    ("Core",[1, 92, 6, 93, 10, 93, 13, 91, 14, 95, 14, 100, 11, 104, 9, 106, 4, 105, 1, 104]),
    ("Core",[1, 106, 6, 107, 10, 107, 12, 105, 13, 109, 13, 114, 10, 118, 9, 120, 4, 119, 1, 118]),
    ("Core",[1, 120, 5, 121, 9, 120, 11, 119, 13, 124, 8, 136, 1, 145]),
    ("Core",[16, 78, 20, 78, 28, 76, 31, 73, 32, 81, 25, 94, 25, 107, 24, 117, 28, 121, 29, 129, 25, 126, 17, 122, 13, 118, 16, 103, 18, 90, 16, 78]),
    ("",[12, 121, 16, 123, 25, 129, 29, 132, 23, 141, 14, 158, 10, 168, 9, 158, 2, 152, 1, 149]),
    ("Legs",[28, 133, 34, 150, 36, 177, 30, 194, 28, 203, 25, 205, 23, 204, 16, 187, 12, 171, 19, 153, 21, 145, 26, 137, 28, 133]),
    ("Legs",[1, 151, 7, 157, 12, 169, 14, 182, 15, 191, 25, 202, 14, 210, 8, 201, 4, 175, 1, 151]),
    ("Legs",[26, 144, 28, 153, 26, 183, 23, 190, 20, 179, 19, 160, 26, 144]),
    ("",[13, 210, 19, 208, 23, 206, 29, 199, 28, 207, 28, 214, 27, 219, 21, 217, 17, 217, 13, 219]),
    ("",[13, 220, 16, 218, 23, 218, 27, 221, 32, 236, 30, 248, 25, 264, 23, 273, 23, 281, 24, 286, 22, 290, 17, 290, 15, 287, 16, 277, 14, 267, 10, 251, 8, 239, 9, 228, 13, 220]),
    ("",[16, 287, 20, 291, 24, 288, 24, 287, 26, 293, 34, 298, 33, 303, 31, 306, 19, 304, 17, 302, 13, 301, 13, 296, 16, 287]),
]

// The female figure is the same drawing reshaped: narrower shoulders, waist and limbs, wider
// hips. Every point moves by one continuous function, so neighboring regions still meet.
private func feminine(_ values: [CGFloat]) -> [CGFloat] {
    // Piecewise-smooth lookup of a value by height on the figure.
    func at(_ y: CGFloat,_ stops: [(CGFloat,CGFloat)]) -> CGFloat {
        guard let next = stops.firstIndex(where:{ $0.0 >= y }) else { return stops[stops.count-1].1 }
        guard next > 0 else { return stops[0].1 }
        let a = stops[next-1], b = stops[next], t = (y-a.0)/(b.0-a.0)
        return a.1+(b.1-a.1)*t*t*(3-2*t)
    }
    var result = values
    for i in stride(from:0,to:values.count,by:2) {
        let x = values[i], y = values[i+1]
        let body = x*at(y,[(35,0.86),(42,0.8),(52,0.87),(75,0.86),(102,0.78),(138,1.07),(165,1.05),(205,0.93),(240,0.92),(285,0.84),(306,0.86)])
        // Arms keep their shape: they slide in with the shoulders and slim around their own axis.
        let axis = 41+(y-70)*0.25
        let arm = axis-5+(x-axis)*0.84
        let edge = at(y,[(45,27),(70,31),(110,33),(140,41)])
        let t = y > 175 ? 0 : min(1,max(0,(x-edge)/8))
        result[i] = body+(arm-body)*t*t*(3-2*t)
        // Leaves room for the bun above the head.
        result[i+1] = y < 35 ? 6+y*29/35 : y
    }
    return result
}
// Tied-back hair, partly behind the head, so it hides no muscles.
private let bun: (String,[CGFloat]) = ("",[0, 0, 4, 0, 7, 2.5, 7, 6, 7, 9, 4, 12, 0, 12])
private let femaleRear = [bun] + rearPaths.map { ($0.0,feminine($0.1)) }
private let femaleFront: [(String,[CGFloat])] = [bun] + frontPaths.filter { $0.0 != "Chest" }.map { ($0.0,feminine($0.1)) } + [
    ("Chest",[1, 49, 8, 49, 17, 49, 23, 51, 27, 56, 27, 62, 27, 68, 27, 77, 21, 81, 14, 81, 7, 81, 2, 78, 1, 72]),
]
