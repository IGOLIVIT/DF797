import SwiftUI

struct GameContainerView: View {
    @EnvironmentObject var gameState: GameStateManager
    @Environment(\.presentationMode) var presentationMode
    
    let gameType: GameType
    let difficulty: Difficulty
    let level: Int
    
    @State private var showTutorial = true
    @State private var gameCompleted = false
    @State private var gameScore = 0
    @State private var earnedFragments: [FragmentType: Int] = [:]
    @State private var gameSuccess = false
    @State private var gameKey = UUID()
    
    var body: some View {
        ZStack {
            Color("PrimaryBackground")
                .ignoresSafeArea()
            
            // Game view
            gameView
                .id(gameKey)
            
            // Tutorial overlay
            if showTutorial {
                TutorialOverlay(gameType: gameType) {
                    withAnimation(.easeOut(duration: 0.3)) {
                        showTutorial = false
                    }
                }
            }
            
            // Results overlay
            if gameCompleted {
                GameResultsView(
                    gameType: gameType,
                    difficulty: difficulty,
                    level: level,
                    score: gameScore,
                    fragments: earnedFragments,
                    success: gameSuccess,
                    onContinue: {
                        presentationMode.wrappedValue.dismiss()
                    },
                    onRetry: {
                        resetGame()
                    }
                )
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                if !gameCompleted {
                    Button(action: { presentationMode.wrappedValue.dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(.white.opacity(0.6))
                    }
                }
            }
            
            ToolbarItem(placement: .principal) {
                if !gameCompleted {
                    VStack(spacing: 2) {
                        Text(gameType.rawValue)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                        Text("\(difficulty.rawValue) - Level \(level)")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white.opacity(0.6))
                    }
                }
            }
        }
    }
    
    @ViewBuilder
    private var gameView: some View {
        switch gameType {
        case .lightningPath:
            LightningPathGame(
                difficulty: difficulty,
                level: level,
                onComplete: handleGameComplete
            )
        case .chargeBalance:
            ChargeBalanceGame(
                difficulty: difficulty,
                level: level,
                onComplete: handleGameComplete
            )
        case .riftReaction:
            RiftReactionGame(
                difficulty: difficulty,
                level: level,
                onComplete: handleGameComplete
            )
        }
    }
    
    private func handleGameComplete(score: Int, success: Bool) {
        gameScore = score
        gameSuccess = success
        
        if success {
            earnedFragments = calculateFragments(score: score)
            gameState.completeLevel(
                gameType: gameType,
                difficulty: difficulty,
                level: level,
                score: score,
                fragments: earnedFragments
            )
        } else {
            gameState.recordGamePlayed()
        }
        
        withAnimation(.easeInOut(duration: 0.4)) {
            gameCompleted = true
        }
    }
    
    private func calculateFragments(score: Int) -> [FragmentType: Int] {
        var fragments: [FragmentType: Int] = [:]
        
        // Award fragments based on score and difficulty
        let baseFragments = max(1, score / 100)
        
        switch difficulty {
        case .easy:
            fragments[.sparkFragment] = baseFragments
        case .medium:
            fragments[.sparkFragment] = baseFragments / 2
            fragments[.arcShard] = baseFragments
        case .hard:
            fragments[.arcShard] = baseFragments / 2
            fragments[.stormSeal] = baseFragments
        }
        
        return fragments
    }
    
    private func resetGame() {
        gameCompleted = false
        gameScore = 0
        earnedFragments = [:]
        gameSuccess = false
        showTutorial = false
        gameKey = UUID()
    }
}

struct TutorialOverlay: View {
    let gameType: GameType
    let onDismiss: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.85)
                .ignoresSafeArea()
            
            VStack(spacing: 30) {
                // Icon
                ZStack {
                    Circle()
                        .fill(Color("PrimaryAccent").opacity(0.2))
                        .frame(width: 100, height: 100)
                    
                    Image(systemName: gameType.iconName)
                        .font(.system(size: 44, weight: .medium))
                        .foregroundColor(Color("PrimaryAccent"))
                }
                
                VStack(spacing: 16) {
                    Text("How to Play")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Text(tutorialText)
                        .font(.system(size: 16, weight: .regular))
                        .foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                        .padding(.horizontal, 30)
                        .fixedSize(horizontal: false, vertical: true)
                }
                
                Button(action: onDismiss) {
                    Text("Got it!")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(Color("PrimaryBackground"))
                        .padding(.horizontal, 50)
                        .padding(.vertical, 16)
                        .background(Color("PrimaryAccent"))
                        .cornerRadius(25)
                        .shadow(color: Color("PrimaryAccent").opacity(0.4), radius: 10, x: 0, y: 5)
                }
                .padding(.top, 10)
            }
            .padding(40)
        }
        .transition(.opacity)
    }
    
    private var tutorialText: String {
        switch gameType {
        case .lightningPath:
            return "Drag your finger to guide the glowing orb through the path. Avoid the obstacles and reach the end zone. Speed increases as you progress!"
        case .chargeBalance:
            return "Keep the energy marker inside the safe zone by using the slider. The zone moves and shrinks over time!"
        case .riftReaction:
            return "Tap the pulsing rings at the exact moment they reach the center. Perfect timing gives bonus points. Miss three and it's over!"
        }
    }
}

struct GameResultsView: View {
    let gameType: GameType
    let difficulty: Difficulty
    let level: Int
    let score: Int
    let fragments: [FragmentType: Int]
    let success: Bool
    let onContinue: () -> Void
    let onRetry: () -> Void
    
    @State private var animateContent = false
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.9)
                .ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 30) {
                    Spacer(minLength: 60)
                    
                    // Result icon
                    ZStack {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [resultColor.opacity(0.3), .clear],
                                    center: .center,
                                    startRadius: 20,
                                    endRadius: 80
                                )
                            )
                            .frame(width: 160, height: 160)
                        
                        Circle()
                            .fill(resultColor.opacity(0.2))
                            .frame(width: 100, height: 100)
                        
                        Image(systemName: success ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(resultColor)
                    }
                    .scaleEffect(animateContent ? 1 : 0.5)
                    .opacity(animateContent ? 1 : 0)
                    
                    // Result text
                    VStack(spacing: 12) {
                        Text(success ? "Level Complete!" : "Try Again")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        
                        Text("\(difficulty.rawValue) - Level \(level)")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.white.opacity(0.6))
                    }
                    .opacity(animateContent ? 1 : 0)
                    
                    // Score
                    VStack(spacing: 8) {
                        Text("Score")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.white.opacity(0.6))
                        
                        Text("\(score)")
                            .font(.system(size: 48, weight: .bold, design: .rounded))
                            .foregroundColor(Color("PrimaryAccent"))
                    }
                    .opacity(animateContent ? 1 : 0)
                    .animation(.easeOut(duration: 0.5).delay(0.2), value: animateContent)
                    
                    // Fragments earned
                    if success && !fragments.isEmpty {
                        VStack(spacing: 16) {
                            Text("Fragments Earned")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.white)
                            
                            HStack(spacing: 20) {
                                ForEach(Array(fragments.keys), id: \.self) { type in
                                    if let count = fragments[type], count > 0 {
                                        FragmentBadge(type: type, count: count)
                                    }
                                }
                            }
                        }
                        .padding(.vertical, 20)
                        .padding(.horizontal, 30)
                        .background(
                            RoundedRectangle(cornerRadius: 20)
                                .fill(Color.white.opacity(0.05))
                        )
                        .opacity(animateContent ? 1 : 0)
                        .animation(.easeOut(duration: 0.5).delay(0.3), value: animateContent)
                    }
                    
                    // Buttons
                    VStack(spacing: 14) {
                        if success {
                            Button(action: onContinue) {
                                HStack {
                                    Text("Continue")
                                    Image(systemName: "arrow.right")
                                }
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(Color("PrimaryBackground"))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color("PrimaryAccent"))
                                .cornerRadius(16)
                            }
                        }
                        
                        Button(action: onRetry) {
                            HStack {
                                Image(systemName: "arrow.clockwise")
                                Text("Retry")
                            }
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.white.opacity(0.1))
                            .cornerRadius(16)
                        }
                        
                        Button(action: onContinue) {
                            Text("Back to Levels")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.white.opacity(0.6))
                        }
                        .padding(.top, 8)
                    }
                    .padding(.horizontal, 30)
                    .opacity(animateContent ? 1 : 0)
                    .animation(.easeOut(duration: 0.5).delay(0.4), value: animateContent)
                    
                    Spacer(minLength: 60)
                }
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                animateContent = true
            }
        }
    }
    
    private var resultColor: Color {
        success ? Color("PrimaryAccent") : .red
    }
}

struct FragmentBadge: View {
    let type: FragmentType
    let count: Int
    
    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(type.color.opacity(0.2))
                    .frame(width: 50, height: 50)
                
                Image(systemName: type.iconName)
                    .font(.system(size: 22))
                    .foregroundColor(type.color)
            }
            
            Text("+\(count)")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.white)
            
            Text(type.rawValue)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
        }
    }
}

#Preview {
    NavigationView {
        GameContainerView(gameType: .lightningPath, difficulty: .easy, level: 1)
            .environmentObject(GameStateManager.shared)
    }
}
