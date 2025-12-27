import SwiftUI

struct RewardsView: View {
    @EnvironmentObject var gameState: GameStateManager
    @State private var animateContent = false
    @State private var selectedFragment: FragmentType?
    
    var body: some View {
        NavigationView {
            ZStack {
                // Background
                Color("PrimaryBackground")
                    .ignoresSafeArea()
                
                // Background pattern
                GeometryReader { geo in
                    ForEach(0..<4, id: \.self) { i in
                        Circle()
                            .stroke(Color("PrimaryAccent").opacity(0.03), lineWidth: 1)
                            .frame(width: CGFloat(150 + i * 100), height: CGFloat(150 + i * 100))
                            .position(x: geo.size.width * 0.3, y: geo.size.height * 0.7)
                    }
                }
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 30) {
                        // Header
                        headerSection
                        
                        // Total fragments
                        totalFragmentsCard
                        
                        // Fragment types
                        fragmentsGrid
                        
                        // Collection progress
                        collectionProgress
                        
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
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Collection")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(Color("PrimaryAccent"))
            
            Text("Energy Fragments")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Text("Collected from completed challenges")
                .font(.system(size: 14, weight: .regular))
                .foregroundColor(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 20)
        .opacity(animateContent ? 1 : 0)
    }
    
    private var totalFragmentsCard: some View {
        HStack(spacing: 20) {
            // Icon
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color("PrimaryAccent").opacity(0.3), .clear],
                            center: .center,
                            startRadius: 20,
                            endRadius: 50
                        )
                    )
                    .frame(width: 100, height: 100)
                
                Image(systemName: "sparkles")
                    .font(.system(size: 40, weight: .medium))
                    .foregroundColor(Color("PrimaryAccent"))
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Total Collected")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
                
                Text("\(gameState.statistics.totalFragments)")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text("fragments")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white.opacity(0.5))
            }
            
            Spacer()
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.08), Color.white.opacity(0.03)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(Color("PrimaryAccent").opacity(0.2), lineWidth: 1)
                )
        )
        .opacity(animateContent ? 1 : 0)
        .offset(y: animateContent ? 0 : 20)
    }
    
    private var fragmentsGrid: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Fragment Types")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.white)
            
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 16),
                GridItem(.flexible(), spacing: 16),
                GridItem(.flexible(), spacing: 16)
            ], spacing: 16) {
                ForEach(FragmentType.allCases) { type in
                    FragmentCard(
                        type: type,
                        count: gameState.collectedFragments[type] ?? 0,
                        isSelected: selectedFragment == type
                    ) {
                        withAnimation(.spring(response: 0.3)) {
                            if selectedFragment == type {
                                selectedFragment = nil
                            } else {
                                selectedFragment = type
                            }
                        }
                    }
                }
            }
        }
        .opacity(animateContent ? 1 : 0)
        .offset(y: animateContent ? 0 : 30)
        .animation(.easeOut(duration: 0.5).delay(0.2), value: animateContent)
    }
    
    private var collectionProgress: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Rarity Tiers")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.white)
            
            VStack(spacing: 12) {
                RarityTierRow(
                    tier: "Common",
                    fragmentType: .sparkFragment,
                    current: gameState.collectedFragments[.sparkFragment] ?? 0,
                    threshold: 50
                )
                
                RarityTierRow(
                    tier: "Rare",
                    fragmentType: .arcShard,
                    current: gameState.collectedFragments[.arcShard] ?? 0,
                    threshold: 30
                )
                
                RarityTierRow(
                    tier: "Epic",
                    fragmentType: .stormSeal,
                    current: gameState.collectedFragments[.stormSeal] ?? 0,
                    threshold: 15
                )
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.white.opacity(0.05))
            )
        }
        .opacity(animateContent ? 1 : 0)
        .offset(y: animateContent ? 0 : 30)
        .animation(.easeOut(duration: 0.5).delay(0.3), value: animateContent)
    }
}

struct FragmentCard: View {
    let type: FragmentType
    let count: Int
    let isSelected: Bool
    let action: () -> Void
    
    @State private var glowAnimation: CGFloat = 0
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                // Icon with glow
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [type.color.opacity(0.4), .clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 40
                            )
                        )
                        .frame(width: 80, height: 80)
                        .scaleEffect(1 + glowAnimation * 0.1)
                    
                    Circle()
                        .fill(type.color.opacity(0.2))
                        .frame(width: 56, height: 56)
                    
                    Image(systemName: type.iconName)
                        .font(.system(size: 26, weight: .medium))
                        .foregroundColor(type.color)
                }
                
                // Count
                Text("\(count)")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                // Name
                Text(type.rawValue)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .padding(.horizontal, 8)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.white.opacity(isSelected ? 0.1 : 0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(isSelected ? type.color.opacity(0.5) : Color.clear, lineWidth: 2)
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
        .onAppear {
            if count > 0 {
                withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                    glowAnimation = 1
                }
            }
        }
    }
}

struct RarityTierRow: View {
    let tier: String
    let fragmentType: FragmentType
    let current: Int
    let threshold: Int
    
    private var progress: CGFloat {
        min(1, CGFloat(current) / CGFloat(threshold))
    }
    
    private var isComplete: Bool {
        current >= threshold
    }
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon
            ZStack {
                Circle()
                    .fill(fragmentType.color.opacity(0.2))
                    .frame(width: 40, height: 40)
                
                Image(systemName: fragmentType.iconName)
                    .font(.system(size: 18))
                    .foregroundColor(fragmentType.color)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(tier)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    Text("\(current)/\(threshold)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                    
                    if isComplete {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundColor(.green)
                    }
                }
                
                // Progress bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.white.opacity(0.1))
                        
                        RoundedRectangle(cornerRadius: 3)
                            .fill(
                                LinearGradient(
                                    colors: [fragmentType.color, fragmentType.color.opacity(0.7)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geo.size.width * progress)
                    }
                }
                .frame(height: 6)
            }
        }
    }
}

#Preview {
    RewardsView()
        .environmentObject(GameStateManager.shared)
}

