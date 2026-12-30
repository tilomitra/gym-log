import SwiftUI
import Foundation
#if os(iOS)
import UIKit
import AVFoundation

// These are standalone bundle PNGs. Resolve them before the first SwiftUI frame.
func artwork(_ name: String) -> Image {
    let image = UIImage(named:name).map { Image(uiImage:$0) } ?? Image(name)
    return image.resizable().interpolation(.high)
}

// The looper owns its queue for the lifetime of a single exercise.
final class LoopView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }
    let player = AVQueuePlayer()
    var looper: AVPlayerLooper?
    var asset = ""
    func update(_ id: String, paused: Bool) {
        guard let url = Bundle.main.url(forResource:id,withExtension:"mp4") else { return }
        if id != asset {
            looper?.disableLooping()
            player.removeAllItems()
            asset = id
            let video = layer as! AVPlayerLayer
            video.videoGravity = .resizeAspect
            video.player = player
            player.isMuted = true
            looper = AVPlayerLooper(player:player,templateItem:AVPlayerItem(url:url))
        }
        if paused { player.pause() } else { player.play() }
    }
}

struct Motion: UIViewRepresentable {
    let id: String
    let paused: Bool
    @Environment(\.colorScheme) var theme
    @Environment(\.scenePhase) private var phase
    func makeUIView(context: Context) -> LoopView { LoopView() }
    func updateUIView(_ uiView: LoopView, context: Context) {
        uiView.update(id + (theme == .light ? "Light" : ""),paused:paused || phase != .active)
    }
    static func dismantleUIView(_ uiView: LoopView, coordinator: ()) { uiView.player.pause() }
}
#endif

struct Cover: View {
    let plate: Bool
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black
                #if os(iOS)
                artwork(plate ? "plate" : "cover").scaledToFill()
                    .frame(width:geometry.size.width,height:geometry.size.height).clipped().offset(y:-15)
                #else
                HStack(spacing:0) {
                    weight(plate ? "45" : "25")
                    weight("30")
                }.rotationEffect(.degrees(20)).offset(x:geometry.size.width*0.22,y:-25)
                #endif
                LinearGradient(gradient:Gradient(colors:[Color.black.opacity(0.82),Color.black.opacity(0.43),Color.clear]),startPoint:.leading,endPoint:.trailing)
                LinearGradient(gradient:Gradient(colors:[Color.clear,Color.black.opacity(0.65)]),startPoint:.center,endPoint:.bottom)
            }.frame(width:geometry.size.width,height:geometry.size.height).clipped()
        }
    }
    func weight(_ label:String) -> some View {
        ZStack {
            Capsule().fill(LinearGradient(gradient:Gradient(colors:[.gray,.white,.gray]),startPoint:.leading,endPoint:.trailing)).frame(width:34,height:100).offset(x:55,y:-85).rotationEffect(.degrees(15))
            Circle().fill(LinearGradient(gradient:Gradient(colors:[Color.red,Color.gray,Color(white:0.16),Color.black]),startPoint:.topLeading,endPoint:.bottomTrailing)).frame(width:127,height:127).offset(x:18,y:-21)
            Circle().fill(Color(white:0.12)).frame(width:124,height:124)
            Circle().stroke(Color(white:0.25),lineWidth:2).frame(width:101,height:101)
            Text(label).font(.system(size:38,weight:.black)).foregroundColor(.gray)
        }.frame(width:130,height:150)
    }
}

struct Still: View {
    let id: String
    // Avoid decoding every full guide when scrolling the library.
    var thumbnail = false
    var body: some View {
        #if os(iOS)
        artwork(thumbnail ? "Thumbnails/" + id : id).scaledToFit()
        #else
        Sketch(id:id,phase:0.4)
        #endif
    }
}
#if !os(iOS)
struct Motion: View {
    let id:String
    let paused:Bool
    var body: some View {
        TimelineView(.animation(minimumInterval:0.08,paused:paused)) { context in
            Sketch(id:id,phase:0.5-0.5*cos(context.date.timeIntervalSince1970*2.094395))
        }
    }
}
// The preview has no AVFoundation. Draw projected keyframes of the same rig.
struct Sketch: View {
    let id: String
    let phase: Double
    struct Piece {
        var paint: Int
        var polygons: [[CGPoint]]
    }
    let colors = [
        Color(white:0.20), Color(white:0.13), Color(red:0.26,green:0.29,blue:0.36),
        Color(white:0.62), Color(white:0.36), Color(white:0.24),
        Color(red:0.24,green:0.30,blue:0.4), Color(red:0.86,green:0.1,blue:0.14),
        Color(white:0.68), Color.red
    ]
    func layers(_ size:CGFloat) -> [Piece] {
        let frame = max(0,min(10,Int((phase*10).rounded())))
        guard let data = Data(base64Encoded:Poses.encoded(id,frame:frame)) else { return [] }
        let scale = size/250
        var pieces:[Piece] = []
        var i = 0
        while i+2 <= data.count {
            let paint = Int(data[i])
            let count = Int(data[i+1])
            i += 2
            var points:[CGPoint] = []
            for _ in 0..<count {
                points.append(CGPoint(x:CGFloat(data[i])*scale,y:CGFloat(data[i+1])*scale))
                i += 2
            }
            if pieces.last?.paint == paint {
                let end = pieces.count-1
                pieces[end].polygons.append(points)
            } else {
                pieces.append(Piece(paint:paint,polygons:[points]))
            }
        }
        return pieces
    }
    var body: some View {
        GeometryReader { g in
            let parts = layers(g.size.width)
            ZStack {
                Color.clear
                ForEach(parts.indices,id:\.self) { i in
                    Path { p in
                        for vertices in parts[i].polygons {
                            p.move(to:vertices[0])
                            for point in vertices.dropFirst() { p.addLine(to:point) }
                            p.closeSubpath()
                        }
                    }.fill(colors[parts[i].paint])
                }
            }.frame(width:g.size.width,height:g.size.width).clipped()
        }
    }
}
#endif
