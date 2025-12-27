import SwiftUI
import Combine

// MARK: - Game Types
enum GameType: String, CaseIterable, Identifiable, Codable {
    case lightningPath = "Lightning Path"
    case chargeBalance = "Charge Balance"
    case riftReaction = "Rift Reaction"
    
    var id: String { rawValue }
    
    var description: String {
        switch self {
        case .lightningPath:
            return "Guide the orb through obstacles"
        case .chargeBalance:
            return "Keep energy in the safe zone"
        case .riftReaction:
            return "Tap pulses at the right moment"
        }
    }
    
    var iconName: String {
        switch self {
        case .lightningPath:
            return "bolt.fill"
        case .chargeBalance:
            return "waveform.path.ecg"
        case .riftReaction:
            return "target"
        }
    }
}

// MARK: - Difficulty
enum Difficulty: String, CaseIterable, Identifiable, Codable {
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"
    
    var id: String { rawValue }
    
    var levels: Int {
        switch self {
        case .easy: return 5
        case .medium: return 5
        case .hard: return 5
        }
    }
    
    var color: Color {
        switch self {
        case .easy: return .green
        case .medium: return Color("PrimaryAccent")
        case .hard: return .red
        }
    }
    
    var speedMultiplier: Double {
        switch self {
        case .easy: return 1.0
        case .medium: return 1.5
        case .hard: return 2.0
        }
    }
}

// MARK: - Fragment Types
enum FragmentType: String, CaseIterable, Identifiable, Codable {
    case sparkFragment = "Spark Fragment"
    case arcShard = "Arc Shard"
    case stormSeal = "Storm Seal"
    
    var id: String { rawValue }
    
    var iconName: String {
        switch self {
        case .sparkFragment: return "sparkle"
        case .arcShard: return "bolt.horizontal.fill"
        case .stormSeal: return "hurricane"
        }
    }
    
    var color: Color {
        switch self {
        case .sparkFragment: return Color("PrimaryAccent")
        case .arcShard: return Color("SecondaryAccent")
        case .stormSeal: return .purple
        }
    }
}

// MARK: - Level Progress
struct LevelProgress: Codable, Identifiable {
    var id: String { "\(gameType.rawValue)-\(difficulty.rawValue)-\(level)" }
    let gameType: GameType
    let difficulty: Difficulty
    let level: Int
    var completed: Bool
    var bestScore: Int
    var fragmentsEarned: [FragmentType: Int]
    
    init(gameType: GameType, difficulty: Difficulty, level: Int) {
        self.gameType = gameType
        self.difficulty = difficulty
        self.level = level
        self.completed = false
        self.bestScore = 0
        self.fragmentsEarned = [:]
    }
}

// MARK: - Game Statistics
struct GameStatistics: Codable {
    var gamesPlayed: Int = 0
    var levelsCompleted: Int = 0
    var totalScore: Int = 0
    var fragmentsCollected: [FragmentType: Int] = [:]
    
    var successRate: Double {
        guard gamesPlayed > 0 else { return 0 }
        return Double(levelsCompleted) / Double(gamesPlayed) * 100
    }
    
    var totalFragments: Int {
        fragmentsCollected.values.reduce(0, +)
    }
}

// MARK: - Game State Manager
class GameStateManager: ObservableObject {
    static let shared = GameStateManager()
    
    @Published var hasCompletedOnboarding: Bool {
        didSet { saveState() }
    }
    
    @Published var levelProgress: [String: LevelProgress] = [:] {
        didSet { saveState() }
    }
    
    @Published var statistics: GameStatistics = GameStatistics() {
        didSet { saveState() }
    }
    
    @Published var collectedFragments: [FragmentType: Int] = [:] {
        didSet { saveState() }
    }
    
    private let userDefaultsKey = "GameStateData"
    
    private init() {
        self.hasCompletedOnboarding = false
        loadState()
    }
    
    // MARK: - Progress Methods
    func getProgress(for gameType: GameType, difficulty: Difficulty, level: Int) -> LevelProgress {
        let key = "\(gameType.rawValue)-\(difficulty.rawValue)-\(level)"
        return levelProgress[key] ?? LevelProgress(gameType: gameType, difficulty: difficulty, level: level)
    }
    
    func isLevelUnlocked(gameType: GameType, difficulty: Difficulty, level: Int) -> Bool {
        if level == 1 && difficulty == .easy { return true }
        
        if level == 1 {
            let previousDifficulty: Difficulty = difficulty == .medium ? .easy : .medium
            let lastLevel = previousDifficulty.levels
            return getProgress(for: gameType, difficulty: previousDifficulty, level: lastLevel).completed
        }
        
        return getProgress(for: gameType, difficulty: difficulty, level: level - 1).completed
    }
    
    func completeLevel(gameType: GameType, difficulty: Difficulty, level: Int, score: Int, fragments: [FragmentType: Int]) {
        let key = "\(gameType.rawValue)-\(difficulty.rawValue)-\(level)"
        var progress = getProgress(for: gameType, difficulty: difficulty, level: level)
        
        progress.completed = true
        progress.bestScore = max(progress.bestScore, score)
        
        for (type, count) in fragments {
            progress.fragmentsEarned[type, default: 0] += count
            collectedFragments[type, default: 0] += count
            statistics.fragmentsCollected[type, default: 0] += count
        }
        
        levelProgress[key] = progress
        statistics.gamesPlayed += 1
        statistics.levelsCompleted += 1
        statistics.totalScore += score
    }
    
    func recordGamePlayed() {
        statistics.gamesPlayed += 1
    }
    
    func getCompletedLevelsCount(for gameType: GameType) -> Int {
        levelProgress.values.filter { $0.gameType == gameType && $0.completed }.count
    }
    
    func getTotalLevelsCount(for gameType: GameType) -> Int {
        Difficulty.allCases.reduce(0) { $0 + $1.levels }
    }
    
    // MARK: - Persistence
    private func saveState() {
        let state = SavedState(
            hasCompletedOnboarding: hasCompletedOnboarding,
            levelProgress: levelProgress,
            statistics: statistics,
            collectedFragments: collectedFragments
        )
        
        if let encoded = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(encoded, forKey: userDefaultsKey)
        }
    }
    
    private func loadState() {
        guard let data = UserDefaults.standard.data(forKey: userDefaultsKey),
              let state = try? JSONDecoder().decode(SavedState.self, from: data) else {
            return
        }
        
        hasCompletedOnboarding = state.hasCompletedOnboarding
        levelProgress = state.levelProgress
        statistics = state.statistics
        collectedFragments = state.collectedFragments
    }
    
    func resetProgress() {
        hasCompletedOnboarding = true
        levelProgress = [:]
        statistics = GameStatistics()
        collectedFragments = [:]
        UserDefaults.standard.removeObject(forKey: userDefaultsKey)
        saveState()
    }
}

// MARK: - Saved State
private struct SavedState: Codable {
    let hasCompletedOnboarding: Bool
    let levelProgress: [String: LevelProgress]
    let statistics: GameStatistics
    let collectedFragments: [FragmentType: Int]
}

