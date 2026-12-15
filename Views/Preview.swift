import SwiftUI

struct Monitor:View {
    let size:(Int,Int), cue:Pair, look:Look
    let still:NSImage?
    let focused:Bool
    var body:some View {
        GeometryReader { geo in
            let aspect=CGFloat(size.0)/CGFloat(size.1)
            let fit=min(geo.size.height,geo.size.width/aspect)
            let h=focused ? min(geo.size.width/aspect*1.10,geo.size.height*2.3) : fit
            let w=h*aspect
            let middle=(look.bandBase + look.bandHeight/2)/1080
            let dy=focused ? max(0,min((h-geo.size.height)/2,h*(0.5-middle))) : 0
            ZStack {
                if let still {
                    Image(nsImage:still).resizable().scaledToFill().frame(width:w,height:h).clipped()
                } else { Coast() }
                Image(nsImage:overlay()).resizable().interpolation(.high)
            }.frame(width:w,height:h).clipShape(RoundedRectangle(cornerRadius:6))
                .position(x:geo.size.width/2,y:geo.size.height/2-dy)
        }.clipped()
    }
    func overlay()->NSImage {
        let frame=size
        let width=1080*Double(frame.0)/Double(frame.1)
        return NSImage(size:NSSize(width:width,height:1080),flipped:false){ rect in
            if look.background {paintBand(look,width)}
            for chinese in [true,false] {
                let row=Typeset(cue,look,chinese,size)
                var attrs:[NSAttributedString.Key:Any]=[.font:row.letter.resolve(row.points),.foregroundColor:row.letter.ink.native()]
                if look.stroke>0 {attrs[.strokeWidth] = -look.stroke; attrs[.strokeColor]=look.outline.native()}
                if look.shadow {
                    let shadow=NSShadow()
                    shadow.shadowOffset=NSSize(width:1,height:-2)
                    shadow.shadowColor=look.shade.native(0.85)
                    shadow.shadowBlurRadius=look.blur
                    attrs[.shadow]=shadow
                }
                let s=NSAttributedString(string:row.text,attributes:attrs)
                let m=s.size()
                s.draw(at:NSPoint(x:(width-m.width)/2,y:row.center-m.height/2))
            }
            return true
        }
    }
}
struct Coast:View {
    var body:some View {
        Canvas { ctx, size in
            let w=size.width,h=size.height
            func color(_ rgb:Int)->Color {Color(red:Double(rgb>>16)/255,green:Double(rgb>>8 & 255)/255,blue:Double(rgb & 255)/255)}
            func gradient(_ colors:[Int],_ a:Double,_ b:Double){
                let path=Path(CGRect(x:0,y:h*a,width:w,height:h*(b-a)))
                ctx.fill(path,with:.linearGradient(Gradient(colors:colors.map(color)),startPoint:CGPoint(x:0,y:h*a),endPoint:CGPoint(x:0,y:h*b)))
            }
            gradient([0x517c98,0xe2bba6,0xffcc88],0,0.55)
            let sun=CGPoint(x:w*0.66,y:h*0.37),r=min(w,h)*0.075
            ctx.fill(Path(ellipseIn:CGRect(x:sun.x-r,y:sun.y-r,width:2*r,height:2*r)),with:.color(color(0xffedbf)))
            gradient([0xe9ad80,0x617b8d,0x2d5169],0.548,1)
            for i in 0..<145 {
                let t=Double(i)/145, y=0.55+0.45*t
                let x=0.66+sin(Double(i)*7.8)*(0.04+0.20*t)
                ctx.fill(Path(CGRect(x:(x-0.026)*w,y:h*y,width:w*(0.006+0.07*abs(cos(Double(i)))),height:h*0.002)),with:.color(color(0xffdb9b).opacity(0.5*(1-t))))
            }
            func ridge(_ start:Double,_ end:Double,_ base:Double,_ rise:Double,_ shade:Int,_ seed:Double) {
                var path=Path()
                path.move(to:CGPoint(x:w*start,y:base*h))
                for j in 0...225 {
                    let t=Double(j)/225
                    let x=start+(end-start)*t
                    let z=1+0.15*sin(9*t+seed)+0.053*sin(27*t)+0.016*sin(100*t+seed)+0.012*sin(252*t)
                    let y=base-rise*pow(1-t,0.77)*z
                    path.addLine(to:CGPoint(x:w*x,y:h*y))
                }
                path.closeSubpath()
                ctx.fill(path,with:.color(color(shade)))
            }
            ridge(1,0.54,0.55,0.14,0xac8380,1)
            ridge(0,0.59,0.568,0.27,0x796e7d,2)
            ridge(1,0.75,0.601,0.16,0x575a6a,3)
            ridge(0,0.46,0.659,0.265,0x364a60,4)
            ridge(0,0.29,0.765,0.22,0x223c4c,6)
            ridge(1,0.80,0.84,0.17,0x162f42,4)
        }
    }
}
