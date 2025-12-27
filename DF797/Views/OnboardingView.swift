import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var gameState: GameStateManager
    @State private var currentPage = 0
    @State private var showContent = false
    
    private let pages: [OnboardingPage] = [
        OnboardingPage(
            title: "Master the Flow",
            subtitle: "Channel raw elemental power through focused challenges",
            iconName: "bolt.circle.fill",
            gradientColors: [Color("SecondaryAccent"), Color("PrimaryBackground")]
        ),
        OnboardingPage(
            title: "React & Focus",
            subtitle: "Test your reflexes, precision, and timing across unique trials",
            iconName: "scope",
            gradientColors: [Color("PrimaryAccent").opacity(0.8), Color("PrimaryBackground")]
        ),
        OnboardingPage(
            title: "Collect Fragments",
            subtitle: "Unlock new levels and gather powerful energy symbols",
            iconName: "sparkles",
            gradientColors: [.purple.opacity(0.7), Color("PrimaryBackground")]
        ),
        OnboardingPage(
            title: "Begin Your Journey",
            subtitle: "Three challenges await. Are you ready?",
            iconName: "hurricane",
            gradientColors: [Color("PrimaryAccent"), Color("SecondaryAccent")]
        )
    ]
    
    var body: some View {
        ZStack {
            Color("PrimaryBackground")
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                TabView(selection: $currentPage) {
                    ForEach(0..<pages.count, id: \.self) { index in
                        OnboardingPageView(page: pages[index], isVisible: currentPage == index)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                
                // Custom page indicator
                HStack(spacing: 12) {
                    ForEach(0..<pages.count, id: \.self) { index in
                        Circle()
                            .fill(currentPage == index ? Color("PrimaryAccent") : Color.white.opacity(0.3))
                            .frame(width: currentPage == index ? 12 : 8, height: currentPage == index ? 12 : 8)
                            .animation(.spring(response: 0.3), value: currentPage)
                    }
                }
                .padding(.bottom, 30)
                
                // Navigation buttons
                HStack(spacing: 20) {
                    if currentPage > 0 {
                        Button(action: {
                            withAnimation(.spring(response: 0.4)) {
                                currentPage -= 1
                            }
                        }) {
                            HStack {
                                Image(systemName: "chevron.left")
                                Text("Back")
                            }
                            .font(.system(size: 17, weight: .medium))
                            .foregroundColor(.white.opacity(0.8))
                            .padding(.horizontal, 24)
                            .padding(.vertical, 14)
                            .background(Color.white.opacity(0.1))
                            .cornerRadius(25)
                        }
                    }
                    
                    Button(action: {
                        if currentPage < pages.count - 1 {
                            withAnimation(.spring(response: 0.4)) {
                                currentPage += 1
                            }
                        } else {
                            withAnimation(.easeInOut(duration: 0.5)) {
                                gameState.hasCompletedOnboarding = true
                            }
                        }
                    }) {
                        HStack {
                            Text(currentPage == pages.count - 1 ? "Start" : "Next")
                            Image(systemName: currentPage == pages.count - 1 ? "arrow.right.circle.fill" : "chevron.right")
                        }
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(Color("PrimaryBackground"))
                        .padding(.horizontal, 32)
                        .padding(.vertical, 14)
                        .background(
                            LinearGradient(
                                colors: [Color("PrimaryAccent"), Color("PrimaryAccent").opacity(0.8)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(25)
                        .shadow(color: Color("PrimaryAccent").opacity(0.4), radius: 10, x: 0, y: 5)
                    }
                }
                .padding(.horizontal, 30)
                .padding(.bottom, 50)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) {
                showContent = true
            }
        }
    }
}

struct OnboardingPage {
    let title: String
    let subtitle: String
    let iconName: String
    let gradientColors: [Color]
}

struct OnboardingPageView: View {
    let page: OnboardingPage
    let isVisible: Bool
    
    @State private var iconScale: CGFloat = 0.5
    @State private var iconRotation: Double = -30
    @State private var textOpacity: Double = 0
    @State private var glowOpacity: Double = 0
    
    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            // Animated icon with glow
            ZStack {
                // Glow effect
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [page.gradientColors[0].opacity(0.6), .clear],
                            center: .center,
                            startRadius: 30,
                            endRadius: 120
                        )
                    )
                    .frame(width: 240, height: 240)
                    .opacity(glowOpacity)
                    .blur(radius: 20)
                
                // Icon background
                Circle()
                    .fill(
                        LinearGradient(
                            colors: page.gradientColors,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 160, height: 160)
                    .shadow(color: page.gradientColors[0].opacity(0.5), radius: 20, x: 0, y: 10)
                
                // Icon
                Image(systemName: page.iconName)
                    .font(.system(size: 70, weight: .medium))
                    .foregroundColor(.white)
                    .scaleEffect(iconScale)
                    .rotationEffect(.degrees(iconRotation))
            }
            .padding(.bottom, 20)
            
            // Text content
            VStack(spacing: 16) {
                Text(page.title)
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                
                Text(page.subtitle)
                    .font(.system(size: 18, weight: .regular))
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 40)
            }
            .opacity(textOpacity)
            
            Spacer()
            Spacer()
        }
        .onChange(of: isVisible) { visible in
            if visible {
                animateIn()
            } else {
                resetAnimation()
            }
        }
        .onAppear {
            if isVisible {
                animateIn()
            }
        }
    }
    
    private func animateIn() {
        withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
            iconScale = 1.0
            iconRotation = 0
        }
        withAnimation(.easeOut(duration: 0.5).delay(0.2)) {
            textOpacity = 1.0
        }
        withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
            glowOpacity = 0.8
        }
    }
    
    private func resetAnimation() {
        iconScale = 0.5
        iconRotation = -30
        textOpacity = 0
        glowOpacity = 0
    }
}

#Preview {
    OnboardingView()
        .environmentObject(GameStateManager.shared)
}

