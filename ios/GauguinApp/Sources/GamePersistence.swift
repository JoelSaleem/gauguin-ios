import Foundation
import GauguinEngine

enum GamePersistence {
    private static var url: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("current-game.json")
    }
    static func save(_ grid: PlayGrid) { try? JSONEncoder().encode(grid).write(to: url) }
    static func load() -> PlayGrid? {
        (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode(PlayGrid.self, from: $0) }
    }
}
