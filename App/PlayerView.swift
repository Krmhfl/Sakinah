import SwiftUI

struct SurahList: View {
    @EnvironmentObject var library: LibraryModel
    @EnvironmentObject var audio: AudioSession
    var title: String
    var ids: [Int]
    var onSelect: () -> Void
    @State private var query = ""
    var body: some View {
        List {
            ForEach(ids.compactMap { id in library.surahs.first { $0.id == id } }.filter {
                query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) || $0.arabic.contains(query) || Int(query) == $0.id
            }) { s in
                Button { audio.open(s.id, queue:ids); onSelect() } label: {
                    HStack { Text(String(format:"%03d",s.id)).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        Text(s.name);Spacer();Text(s.arabic).font(.body)
                    }.padding(.vertical,6)
                }.buttonStyle(.plain).listRowBackground(Color.card)
            }
        }.scrollContentBackground(.hidden).background(Color.forest).navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline).searchable(text:$query,prompt:"Name or number")
    }
}

struct PlaylistView: View {
    @EnvironmentObject var library: LibraryModel
    @EnvironmentObject var audio: AudioSession
    let id: UUID
    let onSelect: () -> Void
    var body: some View {
        if let i = library.playlists.firstIndex(where:{$0.id == id}) {
            List {
                if library.playlists[i].items.isEmpty { Text("Open a surah and tap the playlist button to add it here.").foregroundStyle(.secondary) }
                ForEach(library.playlists[i].items,id:\.self) { number in
                    if let s = library.surahs.first(where:{$0.id == number}) {
                        Button(s.name){audio.open(number,queue:library.playlists[i].items);onSelect()}
                    }
                }.onDelete{library.playlists[i].items.remove(atOffsets:$0)}
                 .onMove{library.playlists[i].items.move(fromOffsets:$0,toOffset:$1)}
            }.navigationTitle(library.playlists[i].name).toolbar{EditButton()}
        }
    }
}

struct Mixer: View {
    @EnvironmentObject var audio: AudioSession
    var body: some View {
        VStack(spacing:8) {
            ForEach(Atmosphere.allCases) { sound in
                HStack {
                    Label(sound.rawValue.capitalized,systemImage:sound.symbol).font(.subheadline).frame(width:108,alignment:.leading)
                    Slider(value:Binding(get:{audio.levels[sound.rawValue] ?? 0},set:{audio.setLevel(sound,$0)})).accessibilityLabel(sound.rawValue)
                }
            }
        }
    }
}

struct PlayerView: View {
    @EnvironmentObject var library: LibraryModel
    @EnvironmentObject var audio: AudioSession
    @Environment(\.dismiss) private var dismiss
    @State private var reading = false
    @State private var newList = false
    @State private var listName = ""
    var surah: Surah? {library.surahs.first{$0.id == audio.selection}}
    var strongest: Atmosphere {Atmosphere.allCases.max { (audio.levels[$0.rawValue] ?? 0) < (audio.levels[$1.rawValue] ?? 0) } ?? .rain}
    var body: some View {
        NavigationStack {
            VStack {
                Picker("View",selection:$reading){Text("Listen").tag(false);Text("Read").tag(true)}.pickerStyle(.segmented).padding(.horizontal)
                if let s = surah {
                    if reading {
                        ScrollView {LazyVStack(alignment:.leading,spacing:22){
                            Text(s.name).font(.largeTitle)
                            Link("Tanzil Project · English by Pickthall",destination:URL(string:"https://tanzil.net")!).font(.caption)
                            ForEach(library.verses[s.id] ?? []) { verse in
                                VStack(alignment:.leading,spacing:12){
                                    Text("\(s.id):\(verse.id)").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                                    Text(verse.arabic).font(.system(size:29)).lineSpacing(9).multilineTextAlignment(.trailing).frame(maxWidth:.infinity,alignment:.trailing)
                                    Text(verse.english).font(.body).lineSpacing(4)
                                    Divider()
                                }
                            }
                        }.padding()}
                    } else {
                        ScrollView { VStack(spacing:18) {
                            ZStack {
                                RoundedRectangle(cornerRadius:24).fill(LinearGradient(colors:[.card,.forest],startPoint:.topLeading,endPoint:.bottomTrailing))
                                Image(systemName:strongest.symbol).font(.system(size:120,weight:.ultraLight)).foregroundColor(.amber.opacity(0.16)).offset(x:65,y:-14).accessibilityHidden(true)
                                VStack(spacing:8){Text(s.arabic).font(.system(size:42)).minimumScaleFactor(0.65);Text(s.name).font(.title3);Text(library.reciter).font(.footnote).foregroundStyle(.secondary)}
                            }.frame(minHeight:186)
                            if library.files[s.id] != nil {
                                if audio.duration > 0 {Slider(value:Binding(get:{min(audio.elapsed,audio.duration)},set:{audio.seek($0)}),in:0...audio.duration).accessibilityLabel("Playback position")}
                                HStack(spacing:34){
                                    Button {audio.advance(-1)} label:{Image(systemName:"backward.end.fill")}.accessibilityLabel("Previous surah")
                                    Button {audio.toggle()} label:{Image(systemName:audio.playing ? "pause.circle.fill":"play.circle.fill").font(.system(size:45))}.accessibilityLabel(audio.playing ? "Pause":"Play")
                                    Button {audio.advance(1)} label:{Image(systemName:"forward.end.fill")}.accessibilityLabel("Next surah")
                                }
                            } else {
                                Text("No recording on this iPhone. The full text is available in Read.").font(.footnote).foregroundStyle(.secondary)
                            }
                            HStack{Label("Recitation",systemImage:"waveform").font(.subheadline).frame(width:108,alignment:.leading);Slider(value:$audio.volume).accessibilityLabel("Recitation volume")}
                            Divider()
                            Mixer()
                        }.padding()}
                    }
                }
            }.foregroundStyle(Color.parchment).background(Color.forest)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement:.navigationBarLeading){Button("Done"){dismiss()}}
                ToolbarItemGroup(placement:.navigationBarTrailing){
                    Button {library.toggle(audio.selection)} label:{Image(systemName:library.favourites.contains(audio.selection) ? "heart.fill":"heart")}.accessibilityLabel("Toggle favourite")
                    Menu {
                        ForEach(library.playlists){list in Button(list.name){library.add(audio.selection,to:list.id)}}
                        Button("New playlist…"){listName = "";newList = true}
                    } label:{Image(systemName:"text.badge.plus")}.accessibilityLabel("Add to playlist")
                }
            }
            .alert("Add to new playlist",isPresented:$newList){TextField("Name",text:$listName);Button("Create"){let name = listName.trimmingCharacters(in:.whitespacesAndNewlines);if !name.isEmpty {library.playlists.append(CollectionList(name:name,items:[audio.selection]))}};Button("Cancel",role:.cancel){}}
        }
    }
}
