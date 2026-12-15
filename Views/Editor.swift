import SwiftUI
import UniformTypeIdentifiers

func timestamp(_ ms:Int)->String {
    String(format:"%02d:%02d:%02d.%03d",ms/3600000,(ms/60000)%60,(ms/1000)%60,ms%1000)
}
struct Editor:View {
    @State var book:Book
    let testMode:Bool
    @State private var cues=Pair.examples
    @State private var selected:Int?=0
    @State private var source:URL?
    @State private var zero=false
    @State private var photo:NSImage?
    @State private var focused=false
    @State private var issue:String?
    @State private var success:URL?
    var direction:Int {category(book.size)}
    var cue:Pair {cues[cues.indices.contains(selected ?? -1) ? selected! : 0]}
    var title:String {source?.deletingPathExtension().lastPathComponent ?? "海岸 · 示例"}
    func load(_ mode:Int) {
        guard let url=file(mode==2 ? "选择中文 SRT" : "选择双语 SRT") else{return}
        let en=mode==2 ? file("选择英文 SRT，条数和时间码须与中文一致") : nil
        if mode==2 && en==nil{return}
        do {
            let parsed=try pairs(url,en,mode)
            selected=0; cues=parsed; source=url
        } catch {issue=error.localizedDescription}
    }
    func chooseImage() {
        let panel=NSOpenPanel()
        panel.message="选择视频截图，仅用于预览，不会导出到项目中。"
        panel.allowedContentTypes=[.image]
        if panel.runModal() == .OK,let url=panel.url {
            if let image=NSImage(contentsOf:url){photo=image}else{issue="无法读取这张图片。"}
        }
    }
    func save() {
        let panel=NSSavePanel()
        panel.nameFieldStringValue=title+"-双层字幕.fcpxml"
        panel.allowedContentTypes=[UTType(filenameExtension:"fcpxml") ?? .xml]
        panel.isExtensionHidden=false
        panel.directoryURL=source?.deletingLastPathComponent()
        guard panel.runModal() == .OK,let url=panel.url else{return}
        guard url.pathExtension.lowercased()=="fcpxml" else{issue="请保存为 .fcpxml 文件。";return}
        do {try export(cues,title,book,zero,url);success=url}
        catch {issue=error.localizedDescription}
    }
    var topbar:some View {
        HStack(spacing:14) {
            Menu {
                Button("双语 SRT · 每条首行为中文"){load(0)}
                Button("双语 SRT · 每条末行为中文"){load(1)}
                Divider()
                Button("两份 SRT · 先中文，后英文"){load(2)}
            } label: {Label("导入 SRT",systemImage:"square.and.arrow.down")}.fixedSize()
            Text(source?.lastPathComponent ?? "海岸 · 示例字幕").lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary)
            Spacer()
            Picker("分辨率",selection:$book.size){
                ForEach(sizes.indices,id:\.self){ i in
                    Text(verbatim:"\(directions[category(i)])  \(sizes[i].0) × \(sizes[i].1)").tag(i)
                }
            }.labelsHidden().fixedSize()
            Picker("帧率",selection:$book.fps){
                ForEach(rates.indices,id:\.self){ i in Text(rates[i].label+" fps").tag(i) }
            }.labelsHidden().fixedSize()
            Button(action:save){Label("导出 FCPXML",systemImage:"square.and.arrow.up")}.buttonStyle(.borderedProminent).keyboardShortcut("e")
        }.controlSize(.large).padding(.horizontal,20).padding(.vertical,12)
    }
    var workspace:some View {
        VStack(spacing:0){
            VStack(spacing:12){
                HStack {
                    Label("实时预览",systemImage:"rectangle.on.rectangle").font(.headline)
                    Spacer()
                    Button {focused.toggle()} label:{
                        Label(focused ? "完整画面" : "放大字幕",systemImage:focused ? "arrow.down.right.and.arrow.up.left" : "plus.magnifyingglass")
                    }.buttonStyle(.bordered)
                    if photo != nil {Button("恢复风景"){photo=nil}.buttonStyle(.plain)}
                    Button {chooseImage()} label:{Label("用截图预览",systemImage:"photo")}.buttonStyle(.bordered)
                }
                Monitor(size:sizes[book.size],cue:cue,look:book.drafts[direction],still:photo,focused:focused)
                HStack {
                    Text(timestamp(cue.a-(zero ? cues[0].a : 0))).monospacedDigit()
                    Spacer()
                    Button{selected=max(0,(selected ?? 0)-1)}label:{Image(systemName:"chevron.left")}.disabled((selected ?? 0)<=0)
                    Text("\((selected ?? 0)+1) / \(cues.count)").monospacedDigit()
                    Button{selected=min(cues.count-1,(selected ?? 0)+1)}label:{Image(systemName:"chevron.right")}.disabled((selected ?? 0)>=cues.count-1)
                    Spacer()
                    Text(timestamp(cue.b-(zero ? cues[0].a : 0))).monospacedDigit()
                }.font(.callout)
            }.padding(18).background(Color(red:0.075,green:0.085,blue:0.105)).environment(\.colorScheme,.dark)
            HStack {
                Text("字幕列表").font(.headline)
                Text("\(cues.count) 组").foregroundStyle(.secondary)
                Spacer()
                Text("选择一行预览").font(.caption).foregroundStyle(.secondary)
            }.padding(.horizontal,18).padding(.vertical,10)
            Divider()
            ScrollViewReader { proxy in
                List(selection:$selected) {
                    ForEach(cues.indices,id:\.self){ i in
                        let pair=cues[i]
                        HStack(spacing:18){
                            Text(timestamp(pair.a-(zero ? cues[0].a : 0))).monospacedDigit().font(.caption).foregroundStyle(.secondary)
                            VStack(alignment:.leading,spacing:3){
                                Text(pair.zh).fontWeight(.medium)
                                Text(pair.en).font(.callout).foregroundStyle(.secondary)
                            }.lineLimit(1)
                            Spacer()
                        }.padding(.vertical,4).contentShape(Rectangle()).tag(i).id(i)
                    }
                }.listStyle(.inset).onChange(of:selected){_,n in if let n {proxy.scrollTo(n)}}
            }.frame(height:170)
        }
    }
    var body:some View {
        VStack(spacing:0){
            topbar
            Divider()
            HStack(spacing:0){
                workspace
                Divider()
                ScrollView { Inspector(book:$book,direction:direction,zero:$zero) }.frame(width:338)
            }
        }.frame(minWidth:940,minHeight:635)
        .onAppear {
            guard testMode && CommandLine.arguments.last?.contains("portrait")==true else{return}
            DispatchQueue.main.asyncAfter(deadline:.now()+0.24) {
                book.size=2
                book.drafts[1].background=true
                book.drafts[1].swap=true
                book.drafts[1].zh.ink=Ink(1,0.8,0.2)
                selected=1
            }
        }
        .onChange(of:book){_,value in if !testMode {value.persist()}}
        .alert("无法完成操作",isPresented:Binding(get:{issue != nil},set:{if !$0 {issue=nil}})){Button("好"){issue=nil}}message:{Text(issue ?? "")}
        .alert("已导出 \(cues.count) 组双语字幕",isPresented:Binding(get:{success != nil},set:{if !$0 {success=nil}})){
            Button("在访达中显示"){if let url=success {NSWorkspace.shared.activateFileViewerSelecting([url])}}
            Button("好",role:.cancel){}
        }message:{Text("在 Final Cut Pro 中选择「文件 → 导入 → XML」。在新项目中框选字幕和底色层，跳过 Gap。按 ⌘C 复制，在原项目第一句字幕的起点按 ⌥V 粘贴。")}
    }
}
