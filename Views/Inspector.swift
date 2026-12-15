import SwiftUI
private struct Swatch:View {
    @Binding var ink:Ink
    let name:String
    var body:some View {
        ColorPicker(name,selection:Binding(get:{ink.color},set:{ink=Ink($0)}),supportsOpacity:false).labelsHidden().help(name)
    }
}
private struct Knob:View {
    let name:String
    @Binding var value:Double
    let range:ClosedRange<Double>
    var unit=""
    var body:some View {
        HStack(spacing:10) {
            Text(name).frame(width:52,alignment:.leading)
            Slider(value:$value,in:range,step:1).accessibilityLabel(name)
            Text("\(Int(value))\(unit)").monospacedDigit().foregroundStyle(.secondary).frame(width:38,alignment:.trailing)
        }
    }
}
private struct FontControl:View {
    @Binding var item:Letter
    let name:String
    static let families=NSFontManager.shared.availableFontFamilies.filter{!$0.hasPrefix(".")}.sorted()
    func faces(_ family:String)->[String] {
        let choices = NSFontManager.shared.availableMembers(ofFontFamily:family)?.compactMap{$0[1] as? String} ?? []
        return choices.isEmpty ? ["Regular"] : choices
    }
    var body:some View {
        VStack(spacing:8){
            HStack {
                Text(name).fontWeight(.semibold)
                Spacer()
                Swatch(ink:$item.ink,name:name+"颜色")
            }
            HStack {
                Picker("字体",selection:Binding(get:{item.family},set:{ new in
                    let list=faces(new)
                    item.family=new
                    if !list.contains(item.face) {item.face=list.contains("Regular") ? "Regular" : list[0]}
                })) {
                    ForEach(Self.families,id:\.self){ family in Text(family).tag(family) }
                }.labelsHidden().frame(maxWidth:.infinity)
                Picker("字形",selection:$item.face) {
                    ForEach(faces(item.family),id:\.self) {Text($0).tag($0)}
                }.labelsHidden().frame(width:112)
            }
            Knob(name:"字号",value:$item.points,range:12...110)
        }
    }
}
struct Inspector:View {
    @Binding var book:Book
    let direction:Int
    @Binding var zero:Bool
    @State private var naming=false
    @State private var title=""
    var choices:[Preset] {book.saved.filter{$0.direction==direction}}
    var cleaned:String {title.trimmingCharacters(in:.whitespacesAndNewlines)}
    var current:Look {book.drafts[direction]}
    var body:some View {
        let style=$book.drafts[direction]
        VStack(alignment:.leading,spacing:13) {
            HStack {
                Label(directions[direction]+"预设",systemImage:"slider.horizontal.3").font(.headline)
                Spacer()
                Button("另存预设…"){title="";naming=true}
            }
            Menu {
                Button("恢复"+directions[direction]+"默认样式"){book.drafts[direction] = .standard(direction)}
                if !choices.isEmpty {
                    Divider()
                    ForEach(choices){ preset in
                        Button(preset.title) {book.drafts[direction]=preset.value}
                    }
                    Divider()
                    Menu("删除预设") {
                        ForEach(choices){ p in Button(p.title,role:.destructive){book.saved.removeAll{$0.id==p.id}} }
                    }
                }
            } label: {
                Text(choices.first{$0.value==current}?.title ?? (current == .standard(direction) ? "默认样式" : "自定义样式"))
            }.menuStyle(.borderedButton)
            Divider()
            Picker("显示顺序",selection:style.swap) {
                Text("中文在上").tag(false)
                Text("英文在上").tag(true)
            }.pickerStyle(.segmented).labelsHidden()
            FontControl(item:style.zh,name:"中文")
            FontControl(item:style.en,name:"英文")
            Divider()
            Knob(name:"行间距",value:style.gap,range:0...96)
            Knob(name:"底部留白",value:style.bottom,range:2...45,unit:"%")
            Divider()
            HStack {
                Knob(name:"描边",value:style.stroke,range:0...12)
                Swatch(ink:style.outline,name:"描边颜色")
            }
            HStack {
                Toggle("阴影",isOn:style.shadow)
                Spacer()
                if current.shadow {
                    Text("模糊").foregroundStyle(.secondary)
                    Slider(value:style.blur,in:0...24,step:1).frame(width:82)
                    Text("\(Int(current.blur))").monospacedDigit().frame(width:18)
                    Swatch(ink:style.shade,name:"阴影颜色")
                }
            }
            HStack {
                Toggle("字幕底色",isOn:style.background)
                Spacer()
                if current.background {
                    Slider(value:style.opacity,in:5...100,step:1).frame(width:85).help("不透明度")
                    Text("\(Int(current.opacity))%").monospacedDigit().frame(width:40)
                    Swatch(ink:style.band,name:"背景颜色")
                }
            }
            if current.background {
                Text("导出时会在 XML 旁生成一张透明 PNG 底图，请和项目一起保留。").font(.caption).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
            }
            Divider()
            Toggle("将第一条字幕对齐到 0 秒",isOn:$zero)
            Text("字号和行间距按画面高度 1080 等比换算，超长单行自动缩小。").font(.caption).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
        }.padding(20)
        .sheet(isPresented:$naming){
            VStack(alignment:.leading,spacing:16) {
                Text("保存"+directions[direction]+"预设").font(.headline)
                TextField("预设名称",text:$title).textFieldStyle(.roundedBorder)
                let existing=choices.contains{$0.title==cleaned}
                HStack {
                    Spacer()
                    Button("取消"){naming=false}.keyboardShortcut(.cancelAction)
                    Button(existing ? "覆盖同名预设" : "保存"){book.save(cleaned);naming=false}
                        .keyboardShortcut(.defaultAction).disabled(cleaned.isEmpty)
                }
            }.padding(24).frame(width:340)
        }
    }
}
