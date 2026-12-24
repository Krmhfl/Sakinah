import SwiftUI
import UniformTypeIdentifiers
import AVFoundation

extension Color {
    static let forest = Color(red: 16/255, green: 22/255, blue: 20/255)
    static let card = Color(red: 26/255, green: 35/255, blue: 32/255)
    static let parchment = Color(red: 242/255, green: 237/255, blue: 227/255)
    static let amber = Color(red: 224/255, green: 164/255, blue: 88/255)
}

@main
struct SakinahApp: App {
    @StateObject private var library: LibraryModel
    @StateObject private var audio: AudioSession
    init() {
        let library = LibraryModel()
        _library = StateObject(wrappedValue: library)
        _audio = StateObject(wrappedValue: AudioSession(library: library))
        UITabBar.appearance().backgroundColor = UIColor(Color.forest)
    }
    var body: some Scene {
        WindowGroup { Home().environmentObject(library).environmentObject(audio).preferredColorScheme(.dark) }
    }
}

struct Home: View {
    @EnvironmentObject var library: LibraryModel
    @EnvironmentObject var audio: AudioSession
    @AppStorage("accent") var accent = "Amber"
    @State var player = false
    @State var settings = false
    @State var create = false
    @State var name = ""
    @State var showMixer = false
    @State var importFiles = false
    var current: Surah? { library.surahs.first { $0.id == audio.selection } }
    var body: some View {
        TabView {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Text("Continue listening").font(.headline)
                        Button { player = true } label: {
                            VStack(alignment: .leading, spacing: 12) {
                                Text(current?.arabic ?? "").font(.largeTitle)
                                HStack { Text(current?.name ?? "Library").font(.title2); Spacer(); Image(systemName: "chevron.right") }
                                Text(library.reciter).font(.subheadline).foregroundStyle(.secondary)
                            }.padding(22).frame(maxWidth: .infinity, alignment: .leading).background(Color.card, in: RoundedRectangle(cornerRadius: 20))
                        }.buttonStyle(.plain)
                        Text("Reciters").font(.headline)
                        NavigationLink {
                            SurahList(title: library.reciter, ids: library.surahs.map(\.id), onSelect: { player = true })
                        } label: {
                            HStack { ZStack { Tile(); Text("HD").font(.headline).padding(6).background(Color.card) }.frame(width: 70,height: 72)
                                VStack(alignment: .leading, spacing: 5) { Text(library.reciter).font(.headline); Text("\(library.files.count) recordings on device").font(.caption) }; Spacer(); Image(systemName:"chevron.right")
                            }.padding(12).background(Color.card, in: RoundedRectangle(cornerRadius: 16))
                        }.buttonStyle(.plain)
                        Button { showMixer = true } label: { Label("Ambient mixer", systemImage: "slider.horizontal.3") }
                    }.padding()
                }.background(Color.forest).navigationTitle("Listen")
                .toolbar { Button { settings = true } label: { Image(systemName:"gearshape") }.accessibilityLabel("Settings") }
                .safeAreaInset(edge: .bottom) { mini }
            }.tabItem { Label("Listen",systemImage:"headphones") }
            NavigationStack {
                List {
                    NavigationLink { SurahList(title:"Favourites",ids:library.favourites.sorted(),onSelect:{player = true}) } label: {Label("Favourites",systemImage:"heart")}
                    ForEach(library.playlists) { list in
                        NavigationLink { PlaylistView(id:list.id, onSelect:{player = true}) } label: {
                            VStack(alignment:.leading){Text(list.name); Text("\(list.items.count) surahs").font(.caption).foregroundStyle(.secondary)}
                        }
                    }.onDelete { library.playlists.remove(atOffsets:$0) }
                }.scrollContentBackground(.hidden).background(Color.forest).navigationTitle("Playlists")
                .toolbar { Button { name = ""; create = true } label: { Image(systemName:"plus") }.accessibilityLabel("Create playlist") }
                .safeAreaInset(edge:.bottom){mini}
            }.tabItem { Label("Playlists",systemImage:"music.note.list") }
            NavigationStack {
                List {
                    Section(library.reciter) {
                        Text("\(library.files.count) of 114 recordings on device")
                        ProgressView(value:Double(library.files.count),total:114)
                        Text("Quran Central permits offline downloads inside its own platforms. Its recordings cannot be downloaded into Sakinah.").font(.footnote)
                        Link("Publisher’s usage terms",destination:URL(string:"https://help.muslimcentral.com/docs/disclaimer/")!)
                        Button("Import permitted local recordings"){importFiles = true}
                        Text("Select only Al-Dokhin recordings you have permission to copy. Each filename must start with the surah number, for example 001. Files exported from Quran Central are excluded.").font(.footnote)
                    }
                    Section("On this iPhone"){
                        ForEach(library.surahs.filter{library.files[$0.id] != nil}) { s in Button(s.name){audio.open(s.id,queue:library.files.keys.sorted());player = true} }
                    }
                }.scrollContentBackground(.hidden).background(Color.forest).navigationTitle("Downloads").safeAreaInset(edge:.bottom){mini}
            }.tabItem { Label("Downloads",systemImage:"arrow.down.circle") }
        }.tint(accent == "Sage" ? .mint : accent == "Sky" ? .cyan : .amber)
        .sheet(isPresented:$player){PlayerView()}
        .sheet(isPresented:$showMixer){NavigationStack { Mixer().padding().navigationTitle("Ambience").safeAreaInset(edge:.bottom){Button(audio.playing ? "Pause" : "Play ambience"){if audio.playing {audio.pause()} else {audio.startAmbience()}}.buttonStyle(.borderedProminent).padding()} }}
        .sheet(isPresented:$settings){NavigationStack { Form {
            Picker("Accent",selection:$accent){ForEach(["Amber","Sage","Sky"],id:\.self){Text($0)}}
            Section("Reading sources"){Text("Arabic · Tanzil Project, Uthmani text"); Text("English · Mohammed Marmaduke Pickthall");Link("Tanzil Project",destination:URL(string:"https://tanzil.net")!)}
            NavigationLink("Credits"){ScrollView {Text((try? String(contentsOf: Bundle.main.url(forResource:"Credits",withExtension:"txt") ?? URL(fileURLWithPath:"/missing"),encoding:.utf8)) ?? "Credits unavailable").padding().textSelection(.enabled)}}
        }.navigationTitle("Settings") }}
        .alert("New playlist",isPresented:$create){TextField("Playlist name",text:$name);Button("Create"){let value = name.trimmingCharacters(in:.whitespacesAndNewlines);if !value.isEmpty {library.playlists.append(CollectionList(name:value))}};Button("Cancel",role:.cancel){}}
        .alert("Sakinah",isPresented: Binding(get:{library.message != nil || audio.error != nil},set:{if !$0 { library.message = nil;audio.error = nil }})){Button("OK") {library.message = nil;audio.error = nil}} message:{Text(library.message ?? audio.error ?? "")}
        .fileImporter(isPresented:$importFiles,allowedContentTypes:[.audio],allowsMultipleSelection:true){result in
            switch result {case .success(let urls): importAudio(urls);case .failure(let error): library.message = error.localizedDescription}
        }
    }
    var mini: some View {
        HStack {
            Button {player = true} label:{HStack { Image(systemName:"headphones");Text(current?.name ?? "Player");Spacer() }}.buttonStyle(.plain)
            Button { if audio.playing || library.files[audio.selection] != nil {audio.toggle()} else {player = true} } label:{Image(systemName:audio.playing ? "pause.fill" : "play.fill").frame(width:44,height:44)}.accessibilityLabel(audio.playing ? "Pause" : "Open player")
        }.font(.subheadline).padding(.horizontal).background(Color.card)
    }
    func importAudio(_ urls: [URL]) {
        var added = 0
        var failed = 0
        for url in urls {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped {url.stopAccessingSecurityScopedResource()} }
            let title = url.deletingPathExtension().lastPathComponent
            let digits = title.prefix(while: { $0.isNumber })
            guard let n = Int(digits), (1...114).contains(n), digits.count <= 3, library.files[n] == nil else {failed += 1;continue}
            do {
                let fm = FileManager.default
                try fm.createDirectory(at:library.directory,withIntermediateDirectories:true)
                let dest = library.directory.appendingPathComponent(String(n)).appendingPathExtension(url.pathExtension)
                let source = try AVAudioPlayer(contentsOf:url)
                guard source.duration > 0 else { failed += 1; continue }
                try fm.copyItem(at:url,to:dest)
                library.files[n] = dest
                added += 1
            } catch {failed += 1}
        }
        library.message = "\(added) imported. \(failed) skipped (duplicate, unreadable, or missing a valid number)."
    }
}

struct Tile: View {
    var body: some View {
        Canvas { ctx, size in
            for i in 0..<5 {
                let inset = CGFloat(i)*6
                var p = Path()
                p.move(to:CGPoint(x:inset,y:size.height))
                p.addLine(to:CGPoint(x:inset,y:size.height*0.43+inset*0.4))
                p.addLine(to:CGPoint(x:size.width/2,y:inset))
                p.addLine(to:CGPoint(x:size.width-inset,y:size.height*0.43+inset*0.4))
                p.addLine(to:CGPoint(x:size.width-inset,y:size.height))
                ctx.stroke(p,with:.color(.amber.opacity(0.55)),lineWidth:1)
            }
        }.accessibilityHidden(true)
    }
}
