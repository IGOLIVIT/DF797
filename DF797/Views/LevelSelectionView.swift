import SwiftUI

struct LevelSelectionView: View {
    @EnvironmentObject var gameState: GameStateManager
    @Environment(\.presentationMode) var presentationMode
    
    let gameType: GameType
    
    @State private var selectedDifficulty: Difficulty = .easy
    @State private var selectedLevel: Int?
    @State private var showingGame = false
    @State private var animateContent = false
    
    var body: some View {
        ZStack {
            Color("PrimaryBackground")
                .ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    // Game info header
                    gameHeader
                    
                    // Difficulty selector
                    difficultySelector
                    
                    // Levels grid
                    levelsGrid
                    
                    Spacer(minLength: 100)
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
            }
            
            // Hidden NavigationLink for game
            if let level = selectedLevel {
                NavigationLink(
                    destination: GameContainerView(
                        gameType: gameType,
                        difficulty: selectedDifficulty,
                        level: level
                    ),
                    isActive: $showingGame
                ) {
                    EmptyView()
                }
                .hidden()
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(action: { presentationMode.wrappedValue.dismiss() }) {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                        Text("Back")
                            .font(.system(size: 17, weight: .medium))
                    }
                    .foregroundColor(Color("PrimaryAccent"))
                }
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                animateContent = true
            }
        }
    }
    
    private var gameHeader: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color("PrimaryAccent"), Color("SecondaryAccent")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 80, height: 80)
                    .shadow(color: Color("PrimaryAccent").opacity(0.4), radius: 15, x: 0, y: 8)
                
                Image(systemName: gameType.iconName)
                    .font(.system(size: 36, weight: .medium))
                    .foregroundColor(.white)
            }
            .scaleEffect(animateContent ? 1 : 0.5)
            .opacity(animateContent ? 1 : 0)
            
            VStack(spacing: 8) {
                Text(gameType.rawValue)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text(gameType.description)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
            }
            .opacity(animateContent ? 1 : 0)
        }
        .padding(.top, 20)
    }
    
    private var difficultySelector: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Difficulty")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.white)
            
            HStack(spacing: 12) {
                ForEach(Difficulty.allCases) { difficulty in
                    DifficultyButton(
                        difficulty: difficulty,
                        isSelected: selectedDifficulty == difficulty,
                        isUnlocked: isDifficultyUnlocked(difficulty)
                    ) {
                        if isDifficultyUnlocked(difficulty) {
                            withAnimation(.spring(response: 0.3)) {
                                selectedDifficulty = difficulty
                            }
                        }
                    }
                }
            }
        }
        .opacity(animateContent ? 1 : 0)
        .offset(y: animateContent ? 0 : 20)
    }
    
    private var levelsGrid: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Levels")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.white)
            
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ], spacing: 12) {
                ForEach(1...selectedDifficulty.levels, id: \.self) { level in
                    LevelCell(
                        level: level,
                        progress: gameState.getProgress(for: gameType, difficulty: selectedDifficulty, level: level),
                        isUnlocked: gameState.isLevelUnlocked(gameType: gameType, difficulty: selectedDifficulty, level: level)
                    ) {
                        if gameState.isLevelUnlocked(gameType: gameType, difficulty: selectedDifficulty, level: level) {
                            selectedLevel = level
                            showingGame = true
                        }
                    }
                }
            }
        }
        .opacity(animateContent ? 1 : 0)
        .offset(y: animateContent ? 0 : 30)
        .animation(.easeOut(duration: 0.5).delay(0.2), value: animateContent)
    }
    
    private func isDifficultyUnlocked(_ difficulty: Difficulty) -> Bool {
        switch difficulty {
        case .easy:
            return true
        case .medium:
            return gameState.getProgress(for: gameType, difficulty: .easy, level: Difficulty.easy.levels).completed
        case .hard:
            return gameState.getProgress(for: gameType, difficulty: .medium, level: Difficulty.medium.levels).completed
        }
    }
}

struct DifficultyButton: View {
    let difficulty: Difficulty
    let isSelected: Bool
    let isUnlocked: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: isUnlocked ? difficultyIcon : "lock.fill")
                    .font(.system(size: 18, weight: .medium))
                
                Text(difficulty.rawValue)
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundColor(isSelected ? Color("PrimaryBackground") : (isUnlocked ? .white : .white.opacity(0.4)))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(isSelected ? difficulty.color : Color.white.opacity(isUnlocked ? 0.1 : 0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(isSelected ? difficulty.color : Color.clear, lineWidth: 2)
            )
        }
        .disabled(!isUnlocked)
    }
    
    private var difficultyIcon: String {
        switch difficulty {
        case .easy: return "hare.fill"
        case .medium: return "tortoise.fill"
        case .hard: return "flame.fill"
        }
    }
}

struct LevelCell: View {
    let level: Int
    let progress: LevelProgress
    let isUnlocked: Bool
    let action: () -> Void
    
    @State private var isPressed = false
    
    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(isUnlocked ? Color.white.opacity(0.08) : Color.white.opacity(0.03))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(
                                progress.completed ? Color("PrimaryAccent").opacity(0.5) : Color.white.opacity(0.1),
                                lineWidth: progress.completed ? 2 : 1
                            )
                    )
                
                VStack(spacing: 8) {
                    if isUnlocked {
                        if progress.completed {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 24))
                                .foregroundColor(Color("PrimaryAccent"))
                        } else {
                            Text("\(level)")
                                .font(.system(size: 28, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                        }
                        
                        if progress.bestScore > 0 {
                            Text("\(progress.bestScore)")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.white.opacity(0.5))
                        }
                    } else {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 20))
                            .foregroundColor(.white.opacity(0.3))
                    }
                }
            }
            .frame(height: 90)
            .scaleEffect(isPressed ? 0.95 : 1.0)
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(!isUnlocked)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if isUnlocked {
                        withAnimation(.easeInOut(duration: 0.1)) {
                            isPressed = true
                        }
                    }
                }
                .onEnded { _ in
                    withAnimation(.easeInOut(duration: 0.1)) {
                        isPressed = false
                    }
                }
        )
    }
}

#Preview {
    NavigationView {
        LevelSelectionView(gameType: .lightningPath)
            .environmentObject(GameStateManager.shared)
    }
}
