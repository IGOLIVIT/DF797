import SwiftUI

@main
struct DF797App: App {
    @StateObject private var gameState = GameStateManager.shared
    
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(gameState)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var gameState: GameStateManager
    
    var body: some View {
        Group {
            if gameState.hasCompletedOnboarding {
                MainTabView()
            } else {
                OnboardingView()
            }
        }
        .animation(.easeInOut, value: gameState.hasCompletedOnboarding)
    }
}

struct MainTabView: View {
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }
                .tag(0)
            
            RewardsView()
                .tabItem {
                    Label("Rewards", systemImage: "sparkles")
                }
                .tag(1)
            
            StatisticsSettingsView()
                .tabItem {
                    Label("Stats", systemImage: "chart.bar.fill")
                }
                .tag(2)
        }
        .tint(Color("PrimaryAccent"))
    }
}
