import Foundation
struct Preset:Codable,Identifiable,Equatable {
    var id=UUID()
    var title:String
    var value:Look
    var direction:Int
}
struct Book:Codable,Equatable {
    var drafts=(0...2).map(Look.standard)
    var saved:[Preset]=[]
    var size=0, fps=2
    static let key="FCPBilingual.editor.v2"
    static func read(_ store:UserDefaults = .standard) -> Book {
        guard let data=store.data(forKey:key),let b=try? JSONDecoder().decode(Book.self,from:data),
              b.drafts.count==3,sizes.indices.contains(b.size),rates.indices.contains(b.fps) else{return Book()}
        return b
    }
    func persist(_ store:UserDefaults = .standard) {
        if let data=try? JSONEncoder().encode(self) {store.set(data,forKey:Self.key)}
    }
    mutating func save(_ title:String) {
        let dir=category(size)
        if let i=saved.firstIndex(where:{$0.title==title && $0.direction==dir}) {saved[i].value=drafts[dir]}
        else {saved.append(Preset(title:title,value:drafts[dir],direction:dir))}
    }
}
