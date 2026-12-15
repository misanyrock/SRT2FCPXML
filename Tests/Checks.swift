import AppKit

@main
struct Checks {
    static func main() throws {
        let suite="local.subtitle.FCPBilingual.tests."+UUID().uuidString
        let store=UserDefaults(suiteName:suite)!
        defer {store.removePersistentDomain(forName:suite)}
        var book=Book()
        book.drafts[0].zh.points=62
        book.drafts[0].gap=27
        book.drafts[0].zh.ink=Ink(1,0.7,0)
        book.drafts[0].en.ink=Ink(0.5,1,1)
        book.drafts[0].en.family="Avenir"
        book.drafts[0].en.face="Book"
        book.save("旅行")
        book.size=2; book.drafts[1].background=true; book.drafts[1].swap=true
        book.drafts[1].zh.ink=Ink(1,0.8,0.2)
        book.save("旅行")
        book.drafts[1].opacity=71
        book.save("旅行")
        book.persist(store)
        let restored=Book.read(store)
        precondition(restored==book && restored.saved.count==2)
        precondition(restored.saved[0].value.zh.points==62 && restored.saved[1].value.opacity==71)
        precondition(restored.drafts[2] == .standard(2))
        let root=URL(fileURLWithPath:CommandLine.arguments[1])
        for index in sizes.indices {
            book.size=index
            let dir=category(index)
            let s=sizes[index]
            let url=root.appendingPathComponent("sample-\(index).fcpxml")
            try export(Pair.examples,"测试 & Test",book,false,url)
            let xml=try String(contentsOf:url,encoding:.utf8)
            precondition(xml.components(separatedBy:"<title ").count==7)
            let style=book.drafts[dir]
            precondition((style.center(true)>style.center(false)) != style.swap)
            if dir==1 {
                let file=xml.components(separatedBy:"src=\"")[1].components(separatedBy:"\"")[0]
                let image=NSBitmapImageRep(data:try Data(contentsOf:URL(string:file)!))!
                precondition(image.pixelsWide==s.0 && image.pixelsHigh==s.1)
                let y=Int(Double(s.1)*(1-style.center(true)/1080))
                precondition(abs(image.colorAt(x:s.0/2,y:y)!.alphaComponent-0.71)<0.01)
                precondition(image.colorAt(x:0,y:0)!.alphaComponent==0)
                precondition(xml.components(separatedBy:"<asset-clip ").count==4)
            } else {
                precondition(!xml.contains("media-rep"))
                if dir==0 {precondition(xml.contains("fontSize=\"62\"") && xml.contains("font=\"Avenir\""))}
            }
        }
        book.size=0;book.drafts[0].shadow=false;book.drafts[0].stroke=0
        let noFx=try document(Pair.examples,"test",rates[2],sizes[0],false,book.drafts[0],nil)
        precondition(!noFx.contains("shadowColor") && !noFx.contains("strokeWidth"))
        print("Style, presets, per-orientation persistence, 7 formats, transparency, matching lanes and timings OK")
    }
}
