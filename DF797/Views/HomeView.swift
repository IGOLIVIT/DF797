import SwiftUI

struct HomeView: View {
    @EnvironmentObject var gameState: GameStateManager
    @State private var selectedGame: GameType?
    @State private var animateCards = false
    
    var body: some View {
        NavigationView {
            ZStack {
                // Background
                LinearGradient(
                    colors: [Color("PrimaryBackground"), Color("PrimaryBackground").opacity(0.95)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                // Subtle pattern overlay
                GeometryReader { geo in
                    ForEach(0..<6, id: \.self) { i in
                        Circle()
                            .stroke(Color("SecondaryAccent").opacity(0.05), lineWidth: 1)
                            .frame(width: CGFloat(100 + i * 80), height: CGFloat(100 + i * 80))
                            .position(x: geo.size.width * 0.8, y: geo.size.height * 0.2)
                    }
                }
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        // Header
                        headerSection
                        
                        // Progress overview
                        progressOverview
                        
                        // Games section
                        gamesSection
                        
                        Spacer(minLength: 100)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                }
                
                // Hidden NavigationLinks
                ForEach(GameType.allCases) { game in
                    NavigationLink(
                        destination: LevelSelectionView(gameType: game),
                        tag: game,
                        selection: $selectedGame
                    ) {
                        EmptyView()
                    }
                    .hidden()
                }
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(.stack)
        .onAppear {
            withAnimation(.easeOut(duration: 0.6).delay(0.2)) {
                animateCards = true
            }
        }
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Welcome Back")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(Color("PrimaryAccent"))
            
            Text("Choose Your Challenge")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 20)
    }
    
    private var progressOverview: some View {
        HStack(spacing: 16) {
            ProgressStatCard(
                title: "Completed",
                value: "\(gameState.statistics.levelsCompleted)",
                icon: "checkmark.circle.fill",
                color: .green
            )
            
            ProgressStatCard(
                title: "Fragments",
                value: "\(gameState.statistics.totalFragments)",
                icon: "sparkles",
                color: Color("PrimaryAccent")
            )
            
            ProgressStatCard(
                title: "Success",
                value: String(format: "%.0f%%", gameState.statistics.successRate),
                icon: "chart.line.uptrend.xyaxis",
                color: Color("SecondaryAccent")
            )
        }
        .opacity(animateCards ? 1 : 0)
        .offset(y: animateCards ? 0 : 20)
    }
    
    private var gamesSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Challenges")
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(.white)
                .padding(.top, 10)
            
            ForEach(Array(GameType.allCases.enumerated()), id: \.element.id) { index, game in
                GameCard(
                    game: game,
                    completedLevels: gameState.getCompletedLevelsCount(for: game),
                    totalLevels: gameState.getTotalLevelsCount(for: game)
                ) {
                    selectedGame = game
                }
                .opacity(animateCards ? 1 : 0)
                .offset(y: animateCards ? 0 : 30)
                .animation(.easeOut(duration: 0.5).delay(Double(index) * 0.1 + 0.3), value: animateCards)
            }
        }
    }
}

struct ProgressStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(color)
            
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(color.opacity(0.2), lineWidth: 1)
                )
        )
    }
}

struct GameCard: View {
    let game: GameType
    let completedLevels: Int
    let totalLevels: Int
    let action: () -> Void
    
    @State private var isPressed = false
    
    private var progressPercentage: CGFloat {
        guard totalLevels > 0 else { return 0 }
        return CGFloat(completedLevels) / CGFloat(totalLevels)
    }
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                HStack(spacing: 16) {
                    // Icon
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color("PrimaryAccent"), Color("SecondaryAccent")],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 56, height: 56)
                        
                        Image(systemName: game.iconName)
                            .font(.system(size: 24, weight: .medium))
                            .foregroundColor(.white)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(game.rawValue)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.white)
                        
                        Text(game.description)
                            .font(.system(size: 14, weight: .regular))
                            .foregroundColor(.white.opacity(0.6))
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(Color("PrimaryAccent"))
                }
                .padding(20)
                
                // Progress bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(Color.white.opacity(0.1))
                        
                        Rectangle()
                            .fill(
                                LinearGradient(
                                    colors: [Color("PrimaryAccent"), Color("PrimaryAccent").opacity(0.7)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geo.size.width * progressPercentage)
                    }
                }
                .frame(height: 4)
                .clipShape(RoundedRectangle(cornerRadius: 2))
                
                // Progress text
                HStack {
                    Text("\(completedLevels)/\(totalLevels) levels")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.5))
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Color.white.opacity(0.02))
            }
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.white.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color("SecondaryAccent").opacity(0.2), lineWidth: 1)
                    )
            )
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .shadow(color: Color.black.opacity(0.2), radius: 10, x: 0, y: 5)
            .scaleEffect(isPressed ? 0.98 : 1.0)
        }
        .buttonStyle(PlainButtonStyle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    withAnimation(.easeInOut(duration: 0.1)) {
                        isPressed = true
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
    HomeView()
        .environmentObject(GameStateManager.shared)
}
