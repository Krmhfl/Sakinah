import Foundation
import SwiftUI

struct Surah: Identifiable, Decodable {
    let id: Int
    let name: String
    let arabic: String
    let count: Int
}

struct Verse: Identifiable {
    let id: Int
    let arabic: String
    let english: String
}

struct CollectionList: Identifiable, Codable {
    var id = UUID()
    var name: String
    var items: [Int] = []
}

final class LibraryModel: ObservableObject {
    let surahs: [Surah]
    let verses: [Int: [Verse]]
    let reciter = "Haitham Al-Dokhin"
    let reciterID = "haitham-al-dokhin"
    @Published var favourites: Set<Int> { didSet { save(favourites, "favourites") } }
    @Published var playlists: [CollectionList] { didSet { save(playlists, "playlists") } }
    @Published var files: [Int: URL] = [:]
    @Published var message: String?
    private let defaults = UserDefaults.standard
    var directory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(reciterID, isDirectory: true)
    }

    init() {
        let meta = Bundle.main.url(forResource: "Surahs", withExtension: "json")
        surahs = meta.flatMap { try? Data(contentsOf: $0) }
            .flatMap { try? JSONDecoder().decode([Surah].self, from: $0) } ?? []
        favourites = Self.load(Set<Int>.self, "favourites") ?? []
        playlists = Self.load([CollectionList].self, "playlists") ?? []
        let arabic = Self.read("Arabic")
        let english = Self.read("English")
        var result: [Int: [Verse]] = [:]
        for surah in surahs {
            result[surah.id] = (1...surah.count).compactMap { n in
                let key = "\(surah.id)|\(n)"
                guard let a = arabic[key], let e = english[key] else { return nil }
                return Verse(id: n, arabic: a, english: e)
            }
        }
        verses = result
        refresh()
    }

    private static func load<T: Decodable>(_ type: T.Type, _ key: String) -> T? {
        UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(type, from: $0) }
    }

    private func save<T: Encodable>(_ value: T, _ key: String) {
        if let data = try? JSONEncoder().encode(value) { defaults.set(data, forKey: key) }
    }

    private static func read(_ name: String) -> [String: String] {
        guard let url = Bundle.main.url(forResource: name, withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return [:] }
        var values: [String: String] = [:]
        for line in text.components(separatedBy: .newlines) {
            let fields = line.split(separator: "|", maxSplits: 2, omittingEmptySubsequences: false)
            guard fields.count == 3, Int(fields[0]) != nil, Int(fields[1]) != nil else { continue }
            values["\(fields[0])|\(fields[1])"] = String(fields[2])
        }
        return values
    }

    func refresh() {
        let urls = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        files = urls.reduce(into: [:]) { result, url in
            if let n = Int(url.deletingPathExtension().lastPathComponent), (1...114).contains(n) { result[n] = url }
        }
    }

    func toggle(_ id: Int) {
        if !favourites.insert(id).inserted { favourites.remove(id) }
    }

    func add(_ id: Int, to list: UUID) {
        guard let i = playlists.firstIndex(where: { $0.id == list }), !playlists[i].items.contains(id) else { return }
        playlists[i].items.append(id)
    }
}
