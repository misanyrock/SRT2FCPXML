import AppKit
import UniformTypeIdentifiers

struct Problem: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}
struct Cue { let a: Int, b: Int, lines: [String] }
struct Rate {
    let label: String, num: Int, den: Int
    init(_ num: Int, _ label: String? = nil) {
        self.num = num; den = label == nil ? 1 : 1001; self.label = label ?? String(num)
    }
    func frame(_ ms: Int) -> Int { (ms * num + 500 * den) / (1000 * den) }
    func time(_ frames: Int) -> String { "\(frames * den)/\(num)s" }
}
let rates = [Rate(24000,"23.976"),Rate(24),Rate(25),Rate(30000,"29.97"),Rate(30),Rate(50),Rate(60000,"59.94"),Rate(60)]
let sizes = [(1920,1080),(3840,2160),(1080,1920),(2160,3840),(1080,1080),(1280,720),(1080,1350)]
func readSRT(_ url: URL) throws -> [Cue] {
    let data = try Data(contentsOf: url)
    let utf16 = data.starts(with:[255,254]) || data.starts(with:[254,255])
    guard let input = String(data:data,encoding:utf16 ? .utf16 : .utf8) else {throw Problem("请用 UTF-8 编码保存 SRT 文件。")}
    let text = input.replacingOccurrences(of:"\u{feff}",with:"").replacingOccurrences(of:"\r\n",with:"\n").replacingOccurrences(of:"\r",with:"\n")
    let blocks = text.components(separatedBy:"\n").map{$0.trimmingCharacters(in:.whitespaces)}.split(whereSeparator:{$0.isEmpty})
    let stamp = #"([0-9]{1,3}):([0-5][0-9]):([0-5][0-9])[,\.]([0-9]{3})"#
    let re = try NSRegularExpression(pattern:"^" + stamp + #"\s*-->\s*"# + stamp + #"(?:\s+.*)?$"#)
    var cues = [Cue]()
    for (i,raw) in blocks.enumerated() {
        var lines = Array(raw)
        if Int(lines[0]) != nil { lines.removeFirst() }
        guard let line = lines.first, let match = re.firstMatch(in:line,range:NSRange(location:0,length:line.utf16.count)) else { throw Problem("第 \(i+1) 条时间码格式有误，请检查 SRT 的空行和时间码。") }
        func ms(_ n:Int) -> Int {
            func field(_ k:Int) -> Int {Int((line as NSString).substring(with:match.range(at:n+k)))!}
            return ((field(0)*60+field(1))*60+field(2))*1000+field(3)
        }
        let a = ms(1), b = ms(5)
        guard a < b, a >= (cues.last?.b ?? 0) else {throw Problem("第 \(i+1) 条时长无效或与上一条重叠，请调整时间码。")}
        let clean = lines.dropFirst().map { line in
            line.replacingOccurrences(of:#"(?i)</?(?:b|i|u|font|span)(?:\s[^>]*)?>"#,with:"",options:.regularExpression)
                .replacingOccurrences(of:"&lt;",with:"<").replacingOccurrences(of:"&gt;",with:">").replacingOccurrences(of:"&amp;",with:"&")
                .trimmingCharacters(in:.whitespacesAndNewlines)
        }.filter{!$0.isEmpty}
        guard !clean.isEmpty else {throw Problem("第 \(i+1) 条没有文字。")}
        cues.append(Cue(a:a,b:b,lines:clean))
    }
    guard !cues.isEmpty else {throw Problem("没有找到字幕。")}
    return cues
}
func xml(_ value:String) -> String {
    value.replacingOccurrences(of:#"[\x00-\x08\x0B\x0C\x0E-\x1F\x{FFFE}\x{FFFF}]"#, with:"",options:.regularExpression)
        .replacingOccurrences(of:"&",with:"&amp;").replacingOccurrences(of:"<",with:"&lt;").replacingOccurrences(of:">",with:"&gt;").replacingOccurrences(of:"\"",with:"&quot;")
}
func file(_ title:String) -> URL? {
    let panel = NSOpenPanel()
    panel.message = title
    panel.allowedContentTypes = [UTType(filenameExtension:"srt") ?? .plainText]
    return panel.runModal() == .OK ? panel.url : nil
}
