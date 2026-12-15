import AppKit
import SwiftUI
let args = CommandLine.arguments
if args.count >= 2 && args[1] == "--convert" {
    do {
        guard args.count >= 6,let rate = rates.first(where:{$0.label == args[3]}),let index = Int(args[4]),sizes.indices.contains(index),let mode = Int(args[5]),(0...2).contains(mode),mode != 2 || args.count >= 7 else {throw Problem("--convert input.srt fps sizeIndex mode [english.srt] [--zero]")}
        let (output,_) = try generate(URL(fileURLWithPath:args[2]),mode == 2 ? URL(fileURLWithPath:args[6]) : nil,mode,rate,sizes[index],args.contains("--zero"))
        print(output,terminator:"")
    } catch {fputs(error.localizedDescription+"\n",stderr);exit(1)}
} else {runGUI()}

class Delegate:NSObject,NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool {true}
}
func runGUI() {
    let app=NSApplication.shared
    let delegate=Delegate()
    app.delegate=delegate
    app.setActivationPolicy(.regular)
    let smoke=args.count==3 && args[1]=="--smoke"
    let menu=NSMenu()
    let appMenu=NSMenu()
    appMenu.addItem(withTitle:"退出双语字幕转换",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
    let appItem=NSMenuItem(); menu.addItem(appItem);appItem.submenu=appMenu
    let edit=NSMenu(title:"编辑")
    for (label,selector,key) in [("剪切","cut:","x"),("拷贝","copy:","c"),("粘贴","paste:","v"),("全选","selectAll:","a")] {
        edit.addItem(withTitle:label,action:Selector(selector),keyEquivalent:key)
    }
    let editItem=NSMenuItem(); menu.addItem(editItem);editItem.submenu=edit
    app.mainMenu=menu
    let config=smoke ? Book() : Book.read()
    let screen=NSScreen.main?.visibleFrame.size ?? NSSize(width:1200,height:800)
    let win=NSWindow(contentRect:NSRect(x:0,y:0,width:min(1140,screen.width-42),height:min(766,screen.height-60)),styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false)
    win.title="双语字幕转换"
    win.isReleasedWhenClosed=false
    let host=NSHostingView(rootView:Editor(book:config,testMode:smoke))
    win.contentView=host
    win.contentMinSize=NSSize(width:940,height:635)
    win.center();win.makeKeyAndOrderFront(nil);app.activate(ignoringOtherApps:true)
    if smoke {
        DispatchQueue.main.asyncAfter(deadline:.now()+1.0) {
            host.layoutSubtreeIfNeeded()
            if let rep=host.bitmapImageRepForCachingDisplay(in:host.bounds) {
                host.cacheDisplay(in:host.bounds,to:rep)
                try? rep.representation(using:.png,properties:[:])?.write(to:URL(fileURLWithPath:args[2]))
            }
            app.terminate(nil)
        }
    }
    withExtendedLifetime((delegate,win)){app.run()}
}
