import SwiftUI
import Combine

struct ChargeBalanceGame: View {
    let difficulty: Difficulty
    let level: Int
    let onComplete: (Int, Bool) -> Void
    
    @State private var markerPosition: CGFloat = 0.5
    @State private var safeZoneCenter: CGFloat = 0.5
    @State private var safeZoneWidth: CGFloat = 0.4
    @State private var score = 0
    @State private var streak = 0
    @State private var maxStreak = 0
    @State private var gameActive = false
    @State private var countdown = 3
    @State private var gameTime: Double = 0
    @State private var maxGameTime: Double = 30
    @State private var lives = 3
    @State private var isInSafeZone = true
    @State private var lastOutOfZoneTime: Double = 0
    @State private var pulseEffect: CGFloat = 0
    @State private var warningIntensity: CGFloat = 0
    @State private var sliderValue: CGFloat = 0.5
    @State private var disturbancePhase: Double = 0
    @State private var gameSize: CGSize = .zero
    @State private var gameEnded = false
    
    private let timer = Timer.publish(every: 0.016, on: .main, in: .common).autoconnect()
    private let countdownTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    private var zoneSpeed: Double {
        (0.3 + Double(level) * 0.1) * difficulty.speedMultiplier
    }
    
    private var minZoneWidth: CGFloat {
        switch difficulty {
        case .easy: return 0.35
        case .medium: return 0.25
        case .hard: return 0.18
        }
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background
                Color("PrimaryBackground")
                    .ignoresSafeArea()
                
                // Background elements
                backgroundElements(in: geometry.size)
                
                // Main game area
                VStack(spacing: 0) {
                    // HUD
                    gameHUD
                        .padding(.top, 60)
                    
                    Spacer()
                    
                    // Balance meter
                    balanceMeter(in: geometry.size)
                        .padding(.horizontal, 30)
                    
                    Spacer()
                    
                    // Control slider
                    controlSlider(in: geometry.size)
                        .padding(.horizontal, 40)
                        .padding(.bottom, 60)
                }
                
                // Countdown overlay
                if countdown > 0 {
                    countdownOverlay
                }
            }
            .onAppear {
                gameSize = geometry.size
                setupGame()
            }
            .onReceive(countdownTimer) { _ in
                if countdown > 0 {
                    countdown -= 1
                    if countdown == 0 {
                        gameActive = true
                        lastOutOfZoneTime = 0
                    }
                }
            }
            .onReceive(timer) { _ in
                if gameActive && !gameEnded {
                    updateGame()
                }
            }
        }
    }
    
    private func backgroundElements(in size: CGSize) -> some View {
        ZStack {
            // Radial pulse from center
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .stroke(
                        Color("PrimaryAccent").opacity(0.1 - Double(i) * 0.03),
                        lineWidth: 2
                    )
                    .frame(
                        width: 150 + CGFloat(i) * 80 + pulseEffect * 20,
                        height: 150 + CGFloat(i) * 80 + pulseEffect * 20
                    )
                    .position(x: size.width / 2, y: size.height / 2)
            }
            
            // Energy lines
            ForEach(0..<8, id: \.self) { i in
                Rectangle()
                    .fill(Color("SecondaryAccent").opacity(0.05))
                    .frame(width: 1, height: size.height)
                    .position(x: size.width * CGFloat(i + 1) / 9, y: size.height / 2)
            }
        }
    }
    
    private var gameHUD: some View {
        HStack {
            // Lives
            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { i in
                    Image(systemName: i < lives ? "bolt.fill" : "bolt")
                        .font(.system(size: 18))
                        .foregroundColor(i < lives ? Color("PrimaryAccent") : .gray.opacity(0.5))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.black.opacity(0.5))
            .cornerRadius(20)
            
            Spacer()
            
            // Streak
            VStack(spacing: 2) {
                Text("Streak")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
                Text("\(streak)")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(Color("PrimaryAccent"))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.black.opacity(0.5))
            .cornerRadius(20)
            
            Spacer()
            
            // Score
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .foregroundColor(Color("PrimaryAccent"))
                Text("\(score)")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.black.opacity(0.5))
            .cornerRadius(20)
            
            Spacer()
            
            // Timer
            HStack(spacing: 6) {
                Image(systemName: "clock.fill")
                    .foregroundColor(gameTime > maxGameTime - 10 ? .red : .white.opacity(0.6))
                Text(String(format: "%.0f", max(0, maxGameTime - gameTime)))
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(gameTime > maxGameTime - 10 ? .red : .white)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.black.opacity(0.5))
            .cornerRadius(20)
        }
        .padding(.horizontal, 20)
    }
    
    private func balanceMeter(in size: CGSize) -> some View {
        VStack(spacing: 20) {
            // Status text
            Text(isInSafeZone ? "BALANCED" : "UNSTABLE!")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(isInSafeZone ? Color("PrimaryAccent") : .red)
                .opacity(isInSafeZone ? 1 : (0.5 + warningIntensity * 0.5))
            
            // Main meter
            ZStack(alignment: .leading) {
                // Background track
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white.opacity(0.1))
                    .frame(height: 80)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(
                                isInSafeZone ? Color("SecondaryAccent").opacity(0.3) : Color.red.opacity(0.5 + warningIntensity * 0.5),
                                lineWidth: 2
                            )
                    )
                
                // Safe zone
                GeometryReader { geo in
                    let zoneX = (safeZoneCenter - safeZoneWidth / 2) * geo.size.width
                    let zoneWidth = max(0, safeZoneWidth * geo.size.width)
                    
                    RoundedRectangle(cornerRadius: 12)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color("PrimaryAccent").opacity(0.4),
                                    Color("PrimaryAccent").opacity(0.2)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: zoneWidth)
                        .offset(x: max(0, zoneX))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color("PrimaryAccent").opacity(0.6), lineWidth: 2)
                                .frame(width: zoneWidth)
                                .offset(x: max(0, zoneX))
                        )
                }
                .frame(height: 72)
                .padding(4)
                
                // Marker
                GeometryReader { geo in
                    let markerX = markerPosition * geo.size.width
                    
                    ZStack {
                        // Marker glow
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        (isInSafeZone ? Color("PrimaryAccent") : .red).opacity(0.5),
                                        .clear
                                    ],
                                    center: .center,
                                    startRadius: 5,
                                    endRadius: 30
                                )
                            )
                            .frame(width: 60, height: 60)
                        
                        // Marker core
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        .white,
                                        isInSafeZone ? Color("PrimaryAccent") : .red
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: 24, height: 24)
                            .shadow(color: (isInSafeZone ? Color("PrimaryAccent") : .red).opacity(0.8), radius: 10)
                    }
                    .position(x: markerX, y: 40)
                }
                .frame(height: 80)
            }
            
            // Zone indicator bars
            HStack(spacing: 4) {
                ForEach(0..<20, id: \.self) { i in
                    let position = CGFloat(i) / 19.0
                    let inZone = position >= (safeZoneCenter - safeZoneWidth / 2) &&
                                 position <= (safeZoneCenter + safeZoneWidth / 2)
                    let isMarkerHere = abs(position - markerPosition) < 0.05
                    
                    RoundedRectangle(cornerRadius: 2)
                        .fill(isMarkerHere ? .white : (inZone ? Color("PrimaryAccent").opacity(0.6) : Color.white.opacity(0.2)))
                        .frame(height: isMarkerHere ? 20 : (inZone ? 16 : 12))
                }
            }
            .frame(height: 20)
        }
    }
    
    private func controlSlider(in size: CGSize) -> some View {
        VStack(spacing: 12) {
            Text("Drag to balance")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.5))
            
            GeometryReader { geo in
                ZStack {
                    // Track
                    RoundedRectangle(cornerRadius: 25)
                        .fill(Color.white.opacity(0.1))
                        .frame(height: 50)
                    
                    // Slider thumb
                    let thumbX = sliderValue * (geo.size.width - 50) + 25
                    
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color("PrimaryAccent"), Color("SecondaryAccent")],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 46, height: 46)
                        .shadow(color: Color("PrimaryAccent").opacity(0.5), radius: 10)
                        .position(x: thumbX, y: 25)
                }
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            if gameActive {
                                let newValue = value.location.x / geo.size.width
                                sliderValue = min(max(newValue, 0), 1)
                            }
                        }
                )
            }
            .frame(height: 50)
        }
    }
    
    private var countdownOverlay: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
            
            VStack(spacing: 20) {
                Text("Balance the Energy")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(.white.opacity(0.7))
                
                Text("\(countdown)")
                    .font(.system(size: 120, weight: .bold, design: .rounded))
                    .foregroundColor(Color("PrimaryAccent"))
                    .shadow(color: Color("PrimaryAccent").opacity(0.5), radius: 20)
            }
        }
    }
    
    private func setupGame() {
        maxGameTime = Double(25 + level * 5)
        safeZoneWidth = max(minZoneWidth, 0.4 - CGFloat(level) * 0.02)
    }
    
    private func updateGame() {
        gameTime += 0.016
        disturbancePhase += 0.016 * zoneSpeed
        
        // Animate pulse
        pulseEffect = CGFloat(sin(gameTime * 2)) * 0.5 + 0.5
        
        // Update marker based on slider with some inertia and disturbance
        let disturbance = sin(disturbancePhase) * (difficulty == .hard ? 0.08 : (difficulty == .medium ? 0.05 : 0.02))
        let targetPosition = sliderValue + CGFloat(disturbance)
        markerPosition = markerPosition + (targetPosition - markerPosition) * 0.1
        markerPosition = min(max(markerPosition, 0.02), 0.98)
        
        // Move safe zone
        let zoneMovement = sin(gameTime * zoneSpeed) * 0.3
        safeZoneCenter = 0.5 + CGFloat(zoneMovement)
        
        // Shrink zone over time (slowly)
        let shrinkRate: CGFloat = 0.001 * CGFloat(difficulty.speedMultiplier)
        safeZoneWidth = max(minZoneWidth, safeZoneWidth - shrinkRate * 0.016)
        
        // Check if in safe zone
        let leftBound = safeZoneCenter - safeZoneWidth / 2
        let rightBound = safeZoneCenter + safeZoneWidth / 2
        let wasInSafeZone = isInSafeZone
        isInSafeZone = markerPosition >= leftBound && markerPosition <= rightBound
        
        if isInSafeZone {
            streak += 1
            maxStreak = max(maxStreak, streak)
            score += 1 + streak / 10
            warningIntensity = 0
            lastOutOfZoneTime = gameTime
        } else {
            warningIntensity = min(1, warningIntensity + 0.05)
            
            // Lose life if out of zone for too long
            if gameTime - lastOutOfZoneTime > 1.5 {
                lives -= 1
                lastOutOfZoneTime = gameTime
                streak = 0
                
                if lives <= 0 {
                    gameActive = false
                    gameEnded = true
                    onComplete(score, false)
                    return
                }
            }
        }
        
        // Reset streak on leaving zone
        if wasInSafeZone && !isInSafeZone {
            streak = 0
        }
        
        // Check time
        if gameTime >= maxGameTime {
            gameActive = false
            gameEnded = true
            let success = lives > 0
            let finalScore = score + (success ? maxStreak * 10 : 0)
            onComplete(finalScore, success)
        }
    }
}

#Preview {
    ChargeBalanceGame(difficulty: .easy, level: 1) { score, success in
        print("Score: \(score), Success: \(success)")
    }
}
