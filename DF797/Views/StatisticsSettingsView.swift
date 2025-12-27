import SwiftUI

struct StatisticsSettingsView: View {
    @EnvironmentObject var gameState: GameStateManager
    @State private var animateContent = false
    @State private var showResetConfirmation = false
    
    var body: some View {
        NavigationView {
            ZStack {
                // Background
                Color("PrimaryBackground")
                    .ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        // Header
                        headerSection
                        
                        // Main stats
                        mainStatsGrid
                        
                        // Game breakdown
                        gameBreakdownSection
                        
                        // Reset button
                        resetSection
                        
                        Spacer(minLength: 100)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                }
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(.stack)
        .onAppear {
            withAnimation(.easeOut(duration: 0.6).delay(0.2)) {
                animateContent = true
            }
        }
        .alert("Reset Progress", isPresented: $showResetConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                gameState.resetProgress()
            }
        } message: {
            Text("This will delete all your progress, including completed levels, scores, and collected fragments. This action cannot be undone.")
        }
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Progress")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(Color("PrimaryAccent"))
            
            Text("Statistics")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 20)
        .opacity(animateContent ? 1 : 0)
    }
    
    private var mainStatsGrid: some View {
        LazyVGrid(columns: [
            GridItem(.flexible(), spacing: 16),
            GridItem(.flexible(), spacing: 16)
        ], spacing: 16) {
            StatCard(
                title: "Games Played",
                value: "\(gameState.statistics.gamesPlayed)",
                icon: "gamecontroller.fill",
                color: Color("PrimaryAccent")
            )
            
            StatCard(
                title: "Levels Done",
                value: "\(gameState.statistics.levelsCompleted)",
                icon: "flag.checkered",
                color: .green
            )
            
            StatCard(
                title: "Success Rate",
                value: String(format: "%.1f%%", gameState.statistics.successRate),
                icon: "chart.pie.fill",
                color: Color("SecondaryAccent")
            )
            
            StatCard(
                title: "Total Score",
                value: formatNumber(gameState.statistics.totalScore),
                icon: "star.fill",
                color: .orange
            )
        }
        .opacity(animateContent ? 1 : 0)
        .offset(y: animateContent ? 0 : 20)
    }
    
    private var gameBreakdownSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Challenge Progress")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.white)
            
            VStack(spacing: 12) {
                ForEach(GameType.allCases) { game in
                    GameProgressRow(
                        game: game,
                        completed: gameState.getCompletedLevelsCount(for: game),
                        total: gameState.getTotalLevelsCount(for: game)
                    )
                }
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.white.opacity(0.05))
            )
        }
        .opacity(animateContent ? 1 : 0)
        .offset(y: animateContent ? 0 : 30)
        .animation(.easeOut(duration: 0.5).delay(0.2), value: animateContent)
    }
    
    private var resetSection: some View {
        VStack(spacing: 16) {
            Divider()
                .background(Color.white.opacity(0.1))
                .padding(.vertical, 10)
            
            Button(action: {
                showResetConfirmation = true
            }) {
                HStack(spacing: 10) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 16, weight: .medium))
                    Text("Reset All Progress")
                        .font(.system(size: 16, weight: .semibold))
                }
                .foregroundColor(.red)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color.red.opacity(0.1))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(Color.red.opacity(0.3), lineWidth: 1)
                        )
                )
            }
            .padding(.top, 10)
        }
        .opacity(animateContent ? 1 : 0)
        .animation(.easeOut(duration: 0.5).delay(0.4), value: animateContent)
    }
    
    private func formatNumber(_ number: Int) -> String {
        if number >= 1000000 {
            return String(format: "%.1fM", Double(number) / 1000000)
        } else if number >= 1000 {
            return String(format: "%.1fK", Double(number) / 1000)
        }
        return "\(number)"
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundColor(color)
                Spacer()
            }
            
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(value)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    
                    Text(title)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                        .lineLimit(1)
                }
                Spacer()
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(color.opacity(0.2), lineWidth: 1)
                )
        )
    }
}

struct GameProgressRow: View {
    let game: GameType
    let completed: Int
    let total: Int
    
    private var progress: CGFloat {
        guard total > 0 else { return 0 }
        return CGFloat(completed) / CGFloat(total)
    }
    
    var body: some View {
        HStack(spacing: 14) {
            // Icon
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color("PrimaryAccent").opacity(0.3), Color("SecondaryAccent").opacity(0.2)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 44, height: 44)
                
                Image(systemName: game.iconName)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(Color("PrimaryAccent"))
            }
            
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(game.rawValue)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    Text("\(completed)/\(total)")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                }
                
                // Progress bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.white.opacity(0.1))
                        
                        RoundedRectangle(cornerRadius: 4)
                            .fill(
                                LinearGradient(
                                    colors: [Color("PrimaryAccent"), Color("SecondaryAccent")],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geo.size.width * progress)
                    }
                }
                .frame(height: 8)
            }
        }
    }
}

#Preview {
    StatisticsSettingsView()
        .environmentObject(GameStateManager.shared)
}

