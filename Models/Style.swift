import SwiftUI
import AppKit

struct Ink: Codable, Equatable {
    var r: Double, g: Double, b: Double
    init(_ r:Double, _ g:Double, _ b:Double) { self.r=r; self.g=g; self.b=b }
    init(_ color: Color) {
        let c = NSColor(color).usingColorSpace(.sRGB) ?? .white
        self.init(c.redComponent,c.greenComponent,c.blueComponent)
    }
    static let white = Ink(1,1,1), black = Ink(0,0,0)
    var color: Color { Color(.sRGB,red:r,green:g,blue:b) }
    func native(_ alpha: Double = 1) -> NSColor { NSColor(srgbRed:r,green:g,blue:b,alpha:alpha) }
    var xmlRGB: String {
        [r,g,b].map { v in String(format:"%.6f",v <= 0.04045 ? v / 12.92 : pow((v+0.055)/1.055,2.4)) }.joined(separator:" ")
    }
}
struct Letter: Codable, Equatable {
    var family:String
    var face:String
    var points:Double
    var ink:Ink = .white
    func resolve(_ pts:Double) -> NSFont {
        let descriptor = NSFontDescriptor(fontAttributes:[.family:family,.face:face])
        return NSFont(descriptor:descriptor,size:pts) ?? NSFont(name:family,size:pts) ?? .systemFont(ofSize:pts)
    }
}
struct Look: Codable, Equatable {
    var zh = Letter(family:"PingFang SC",face:"Semibold",points:50)
    var en = Letter(family:"Helvetica Neue",face:"Medium",points:36)
    var swap = false
    var bottom = 8.0, gap = 24.0
    var stroke = 2.0, outline = Ink.black
    var shadow = true, shade = Ink.black, blur = 4.0
    var background = false, band = Ink.black, opacity = 60.0
    static func standard(_ orientation:Int) -> Look {
        var look = Look()
        if orientation == 1 {look.zh.points=32; look.en.points=23; look.bottom=15; look.gap=16}
        if orientation == 2 {look.zh.points=42; look.en.points=30; look.bottom=10; look.gap=20}
        return look
    }
    // All layout constants are in a 1080-unit-high reference frame.
    var bandHeight:Double { (zh.points+en.points)*1.16 + gap + 28 }
    var bandBase:Double { bottom * 10.8 - 14 }
    func center(_ chinese:Bool) -> Double {
        let upper = chinese != swap
        let line = chinese ? zh : en
        let lower = swap ? zh : en
        return bottom * 10.8 + (upper ? lower.points * 1.16 + gap : 0) + line.points * 0.58
    }
}
func category(_ index:Int) -> Int { let s=sizes[index]; return s.0>s.1 ? 0 : (s.0<s.1 ? 1 : 2) }
let directions = ["横屏","竖屏","方形"]
struct Pair {
    let a:Int, b:Int, zh:String, en:String
    static let examples = [
        Pair(a:0,b:3040,zh:"沿着海岸，一直向西。",en:"Follow the coast westward."),
        Pair(a:3280,b:6400,zh:"太阳快落山时，我们到了海边。",en:"We reached the shore just before sunset."),
        Pair(a:6900,b:9840,zh:"明天，我们再出发。",en:"Tomorrow, we set off again.")
    ]
}
struct Typeset {
    let text:String, letter:Letter, points:Double, center:Double
    init(_ cue:Pair,_ style:Look,_ zh:Bool,_ size:(Int,Int)) {
        let l = zh ? style.zh : style.en
        letter=l; text=zh ? cue.zh : cue.en; center=style.center(zh)
        let width=(text as NSString).size(withAttributes:[.font:l.resolve(l.points)]).width
        let maxWidth=1080*Double(size.0)/Double(size.1)*0.87
        points=max(1,floor(l.points*min(1,maxWidth/max(1,width))))
    }
}
