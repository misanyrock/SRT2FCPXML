import AppKit
func pairs(_ src:URL, _ second:URL?, _ mode:Int) throws -> [Pair] {
    let cues=try readSRT(src), translations=try second.map(readSRT)
    if let en=translations, en.count != cues.count {throw Problem("中文有 \(cues.count) 条，英文有 \(en.count) 条。请保持相同的分段和时间码。")}
    return try cues.enumerated().map { i,cue in
        let zh:String, en:String
        if let other=translations?[i] {
            guard other.a==cue.a && other.b==cue.b else {throw Problem("第 \(i+1) 条中英文时间码不同，请先同步两份 SRT。")}
            zh=cue.lines.joined(); en=other.lines.joined(separator:" ")
        } else {
            guard cue.lines.count>=2 else {throw Problem("第 \(i+1) 条缺少第二行。请先补上译文，或选择两份 SRT 模式。")}
            if mode==1 {en=cue.lines.dropLast().joined(separator:" "); zh=cue.lines.last!}
            else {zh=cue.lines[0]; en=cue.lines.dropFirst().joined(separator:" ")}
        }
        return Pair(a:cue.a,b:cue.b,zh:zh,en:en)
    }
}
func generate(_ src:URL,_ second:URL?,_ mode:Int,_ rate:Rate,_ size:(Int,Int),_ firstZero:Bool)throws->(String,Int) {
    let list=try pairs(src,second,mode)
    let look=Look.standard(size.0>size.1 ? 0 : (size.0<size.1 ? 1 : 2))
    return (try document(list,src.deletingPathExtension().lastPathComponent,rate,size,firstZero,look,nil),list.count)
}
func document(_ cues:[Pair],_ title:String,_ rate:Rate,_ size:(Int,Int),_ firstZero:Bool,_ style:Look,_ backing:URL?)throws->String {
    guard let first=cues.first,let last=cues.last else {throw Problem("请先导入字幕。")}
    let origin=firstZero ? first.a : 0
    let duration=rate.time(rate.frame(last.b-origin)), name=xml(title)
    let (w,h)=size
    let media=backing.map { """

        <format id="r3" name="FFVideoFormatRateUndefined" width="\(w)" height="\(h)"/>
        <asset id="r4" name="字幕底色" start="0s" duration="0s" hasVideo="1" format="r3" videoSources="1">
          <media-rep kind="original-media" src="\(xml($0.absoluteString))"/>
        </asset>
    """ } ?? ""
    var output = """
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE fcpxml>
    <fcpxml version="1.10">
      <resources>
        <format id="r1" frameDuration="\(rate.time(1))" width="\(w)" height="\(h)" colorSpace="1-1-1 (Rec. 709)"/>
        <effect id="r2" name="Basic Title" uid=".../Titles.localized/Bumper:Opener.localized/Basic Title.localized/Basic Title.moti"/>\(media)
      </resources>
      <project name="\(name) · 双语字幕">
        <sequence format="r1" duration="\(duration)" tcStart="0s" tcFormat="NDF" audioLayout="stereo" audioRate="48k">
          <spine>
            <gap name="Gap" offset="0s" start="0s" duration="\(duration)">
    """
    for (i,cue) in cues.enumerated() {
        let a=rate.frame(cue.a-origin), b=rate.frame(cue.b-origin)
        guard b>a else {throw Problem("第 \(i+1) 条不足一帧，请延长字幕时长。")}
        let span="offset=\"\(rate.time(a))\" start=\"0s\" duration=\"\(rate.time(b-a))\""
        if backing != nil {output += "\n          <asset-clip ref=\"r4\" lane=\"1\" \(span) name=\"字幕底色\"/>"}
        for n in 1...2 {
            let chinese=n==1, id="ts\(2*i+n)", lane=n+(backing == nil ? 0 : 1)
            let row=Typeset(cue,style,chinese,size)
            let font=row.letter, y=String(format:"%.5f",row.center/10.8-50)
            var attrs="font=\"\(xml(font.family))\" fontFace=\"\(xml(font.face))\" fontSize=\"\(Int(row.points))\" fontColor=\"\(font.ink.xmlRGB) 1\" alignment=\"center\""
            if style.stroke>0 {attrs += " strokeColor=\"\(style.outline.xmlRGB) 1\" strokeWidth=\"-\(style.stroke)\""}
            if style.shadow {attrs += " shadowColor=\"\(style.shade.xmlRGB) 0.85\" shadowOffset=\"1 -2\" shadowBlurRadius=\"\(style.blur)\""}
            output += """

                      <title ref="r2" lane="\(lane)" \(span) name="\(chinese ? "中文" : "英文") \(i+1) · \(xml(String(row.text.prefix(28))))">
                        <text><text-style ref="\(id)">\(xml(row.text))</text-style></text>
                        <text-style-def id="\(id)"><text-style \(attrs)/></text-style-def>
                        <adjust-transform position="0 \(y)"/>
                      </title>
            """
        }
    }
    return output+"\n        </gap>\n      </spine>\n    </sequence>\n  </project>\n</fcpxml>\n"
}
func paintBand(_ style:Look,_ width:Double) {
    style.band.native(style.opacity/100).setFill()
    NSBezierPath(roundedRect:NSRect(x:width*0.04,y:style.bandBase,width:width*0.92,height:style.bandHeight),xRadius:12,yRadius:12).fill()
}
func export(_ cues:[Pair],_ title:String,_ book:Book,_ zero:Bool,_ url:URL)throws {
    let size=sizes[book.size], look=book.drafts[category(book.size)]
    let backing=look.background ? url.deletingLastPathComponent().appendingPathComponent("字幕底色-\(UUID().uuidString.prefix(10)).png") : nil
    let body=try document(cues,title,rates[book.fps],size,zero,look,backing)
    if let backing {
        guard let bitmap=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:size.0,pixelsHigh:size.1,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0),
              let context=NSGraphicsContext(bitmapImageRep:bitmap) else{throw Problem("无法生成背景图。")}
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current=context
        let k=Double(size.1)/1080
        context.cgContext.clear(CGRect(x:0,y:0,width:size.0,height:size.1))
        context.cgContext.scaleBy(x:k,y:k)
        paintBand(look,Double(size.0)/k)
        NSGraphicsContext.restoreGraphicsState()
        guard let png=bitmap.representation(using:.png,properties:[:]) else{throw Problem("无法保存背景图。")}
        try png.write(to:backing,options:.withoutOverwriting)
    }
    do {try body.write(to:url,atomically:true,encoding:.utf8)}
    catch { if let backing {try? FileManager.default.removeItem(at:backing)}; throw error }
}
