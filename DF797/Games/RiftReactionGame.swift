import SwiftUI
import Combine

struct RiftReactionGame: View {
    let difficulty: Difficulty
    let level: Int
    let onComplete: (Int, Bool) -> Void
    
    @State private var pulses: [ReactionPulse] = []
    @State private var score = 0
    @State private var combo = 0
    @State private var maxCombo = 0
    @State private var misses = 0
    @State private var maxMisses = 3
    @State private var gameActive = false
    @State private var countdown = 3
    @State private var gameTime: Double = 0
    @State private var maxGameTime: Double = 45
    @State private var pulsesSpawned = 0
    @State private var totalPulsesToSpawn = 15
    @State private var lastSpawnTime: Double = -10
    @State private var centerGlow: CGFloat = 0
    @State private var hitFeedback: HitFeedback?
    @State private var perfectHits = 0
    @State private var goodHits = 0
    @State private var gameEnded = false
    
    private let timer = Timer.publish(every: 0.016, on: .main, in: .common).autoconnect()
    private let countdownTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    private var spawnInterval: Double {
        max(0.8, 2.0 - Double(level) * 0.15) / difficulty.speedMultiplier
    }
    
    private var pulseSpeed: Double {
        (1.2 + Double(level) * 0.2) * difficulty.speedMultiplier
    }
    
    var body: some View {
        GeometryReader { geometry in
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            let targetRadius: CGFloat = 50
            
            ZStack {
                // Background
                Color("PrimaryBackground")
                    .ignoresSafeArea()
                
                // Background pattern
                gameBackground(center: center, size: geometry.size)
                
                // Pulses
                ForEach(pulses) { pulse in
                    PulseView(pulse: pulse, targetRadius: targetRadius)
                        .position(center)
                }
                
                // Target zone
                targetZone(radius: targetRadius)
                    .position(center)
                
                // Hit feedback
                if let feedback = hitFeedback {
                    HitFeedbackView(feedback: feedback)
                        .position(center)
                }
                
                // HUD
                VStack {
                    gameHUD
                    Spacer()
                    missIndicators
                        .padding(.bottom, 100)
                }
                
                // Tap instruction
                if gameActive && pulses.isEmpty && pulsesSpawned < totalPulsesToSpawn {
                    Text("Wait for pulses...")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white.opacity(0.5))
                        .position(x: center.x, y: center.y + 120)
                }
                
                // Countdown
                if countdown > 0 {
                    countdownOverlay
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                if gameActive && !gameEnded {
                    handleTap()
                }
            }
            .onAppear {
                setupGame()
            }
            .onReceive(countdownTimer) { _ in
                if countdown > 0 {
                    countdown -= 1
                    if countdown == 0 {
                        gameActive = true
                        lastSpawnTime = 0
                    }
                }
            }
            .onReceive(timer) { _ in
                if gameActive && !gameEnded {
                    updateGame(targetRadius: targetRadius)
                }
            }
        }
    }
    
    private func gameBackground(center: CGPoint, size: CGSize) -> some View {
        ZStack {
            // Concentric rings
            ForEach(0..<5, id: \.self) { i in
                Circle()
                    .stroke(
                        Color("SecondaryAccent").opacity(0.1 - Double(i) * 0.015),
                        lineWidth: 1
                    )
                    .frame(
                        width: CGFloat(100 + i * 60),
                        height: CGFloat(100 + i * 60)
                    )
                    .position(center)
            }
            
            // Radial lines
            ForEach(0..<8, id: \.self) { i in
                Rectangle()
                    .fill(Color("SecondaryAccent").opacity(0.05))
                    .frame(width: 1, height: 300)
                    .rotationEffect(.degrees(Double(i) * 45))
                    .position(center)
            }
            
            // Center glow
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color("PrimaryAccent").opacity(0.2 * centerGlow),
                            .clear
                        ],
                        center: .center,
                        startRadius: 20,
                        endRadius: 100
                    )
                )
                .frame(width: 200, height: 200)
                .position(center)
        }
    }
    
    private func targetZone(radius: CGFloat) -> some View {
        ZStack {
            // Outer ring
            Circle()
                .stroke(
                    LinearGradient(
                        colors: [Color("PrimaryAccent"), Color("SecondaryAccent")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 4
                )
                .frame(width: radius * 2, height: radius * 2)
                .shadow(color: Color("PrimaryAccent").opacity(0.5), radius: 10)
            
            // Inner dot
            Circle()
                .fill(Color("PrimaryAccent"))
                .frame(width: 12, height: 12)
                .shadow(color: Color("PrimaryAccent"), radius: 8)
        }
    }
    
    private var gameHUD: some View {
        HStack {
            // Combo
            VStack(spacing: 2) {
                Text("Combo")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
                Text("×\(combo)")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(combo > 5 ? Color("PrimaryAccent") : .white)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.black.opacity(0.5))
            .cornerRadius(20)
            
            Spacer()
            
            // Progress
            VStack(spacing: 2) {
                Text("Progress")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
                Text("\(perfectHits + goodHits)/\(totalPulsesToSpawn)")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.black.opacity(0.5))
            .cornerRadius(20)
            
            Spacer()
            
            // Score
            HStack(spacing: 6) {
                Image(systemName: "star.fill")
                    .foregroundColor(Color("PrimaryAccent"))
                Text("\(score)")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.black.opacity(0.5))
            .cornerRadius(20)
        }
        .padding(.horizontal, 20)
        .padding(.top, 60)
    }
    
    private var missIndicators: some View {
        HStack(spacing: 12) {
            ForEach(0..<maxMisses, id: \.self) { i in
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.3), lineWidth: 2)
                        .frame(width: 24, height: 24)
                    
                    if i < misses {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.red)
                    }
                }
            }
        }
    }
    
    private var countdownOverlay: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
            
            VStack(spacing: 20) {
                Text("Tap the pulses!")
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
        totalPulsesToSpawn = 10 + level * 3
        maxGameTime = Double(totalPulsesToSpawn) * spawnInterval + 10
    }
    
    private func updateGame(targetRadius: CGFloat) {
        gameTime += 0.016
        
        // Animate center glow
        centerGlow = 0.5 + 0.5 * CGFloat(sin(gameTime * 3))
        
        // Spawn pulses
        if pulsesSpawned < totalPulsesToSpawn && gameTime - lastSpawnTime >= spawnInterval {
            spawnPulse()
            lastSpawnTime = gameTime
        }
        
        // Update pulses
        var missedPulse = false
        for i in pulses.indices.reversed() {
            pulses[i].progress += 0.016 * pulseSpeed / 3.0
            
            // Remove if passed target
            if pulses[i].progress > 1.3 {
                pulses.remove(at: i)
                missedPulse = true
            }
        }
        
        if missedPulse {
            handleMiss()
        }
        
        // Clear hit feedback
        if let feedback = hitFeedback, gameTime - feedback.time > 0.5 {
            withAnimation(.easeOut(duration: 0.2)) {
                hitFeedback = nil
            }
        }
        
        // Check game over conditions
        if misses >= maxMisses {
            gameActive = false
            gameEnded = true
            onComplete(score, false)
            return
        }
        
        if pulsesSpawned >= totalPulsesToSpawn && pulses.isEmpty {
            gameActive = false
            gameEnded = true
            let success = misses < maxMisses
            let finalScore = score + (maxCombo * 20) + (perfectHits * 50)
            onComplete(finalScore, success)
        }
    }
    
    private func spawnPulse() {
        let newPulse = ReactionPulse(
            id: pulsesSpawned,
            startRadius: 250,
            color: pulseColors[pulsesSpawned % pulseColors.count]
        )
        pulses.append(newPulse)
        pulsesSpawned += 1
    }
    
    private let pulseColors: [Color] = [
        Color("PrimaryAccent"),
        Color("SecondaryAccent"),
        .purple,
        .cyan
    ]
    
    private func handleTap() {
        // Find closest pulse to target
        guard let closestIndex = pulses.indices.min(by: { abs(pulses[$0].progress - 1.0) < abs(pulses[$1].progress - 1.0) }) else {
            return
        }
        
        let pulse = pulses[closestIndex]
        let accuracy = abs(pulse.progress - 1.0)
        
        if accuracy < 0.08 {
            // Perfect hit
            pulses.remove(at: closestIndex)
            let points = 100 + combo * 10
            score += points
            combo += 1
            maxCombo = max(maxCombo, combo)
            perfectHits += 1
            
            hitFeedback = HitFeedback(type: .perfect, time: gameTime)
            centerGlow = 1.0
            
        } else if accuracy < 0.18 {
            // Good hit
            pulses.remove(at: closestIndex)
            let points = 50 + combo * 5
            score += points
            combo += 1
            maxCombo = max(maxCombo, combo)
            goodHits += 1
            
            hitFeedback = HitFeedback(type: .good, time: gameTime)
            
        } else if accuracy < 0.35 {
            // Early/late - still counts but breaks combo
            pulses.remove(at: closestIndex)
            score += 20
            combo = 0
            goodHits += 1
            
            hitFeedback = HitFeedback(type: .early, time: gameTime)
            
        } else {
            // Miss - tapped too early
            hitFeedback = HitFeedback(type: .miss, time: gameTime)
        }
    }
    
    private func handleMiss() {
        misses += 1
        combo = 0
        hitFeedback = HitFeedback(type: .miss, time: gameTime)
    }
}

struct ReactionPulse: Identifiable {
    let id: Int
    var progress: Double // 0 = spawn, 1 = target
    let startRadius: CGFloat
    let color: Color
    
    init(id: Int, startRadius: CGFloat, color: Color) {
        self.id = id
        self.progress = 0
        self.startRadius = startRadius
        self.color = color
    }
    
    var currentRadius: CGFloat {
        let targetRadius: CGFloat = 50
        return startRadius - (startRadius - targetRadius) * CGFloat(progress)
    }
    
    var opacity: Double {
        if progress < 0.3 {
            return progress / 0.3
        } else if progress > 1.0 {
            return max(0, 1 - (progress - 1.0) / 0.3)
        }
        return 1.0
    }
}

struct PulseView: View {
    let pulse: ReactionPulse
    let targetRadius: CGFloat
    
    var body: some View {
        Circle()
            .stroke(
                pulse.color,
                lineWidth: pulse.progress > 0.8 && pulse.progress < 1.2 ? 6 : 3
            )
            .frame(width: pulse.currentRadius * 2, height: pulse.currentRadius * 2)
            .opacity(pulse.opacity)
            .shadow(color: pulse.color.opacity(0.5), radius: pulse.progress > 0.9 ? 15 : 5)
    }
}

enum HitType {
    case perfect
    case good
    case early
    case miss
    
    var text: String {
        switch self {
        case .perfect: return "PERFECT!"
        case .good: return "GOOD"
        case .early: return "EARLY"
        case .miss: return "MISS"
        }
    }
    
    var color: Color {
        switch self {
        case .perfect: return Color("PrimaryAccent")
        case .good: return .green
        case .early: return .orange
        case .miss: return .red
        }
    }
}

struct HitFeedback: Identifiable {
    let id = UUID()
    let type: HitType
    let time: Double
}

struct HitFeedbackView: View {
    let feedback: HitFeedback
    
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 1
    
    var body: some View {
        Text(feedback.type.text)
            .font(.system(size: 28, weight: .black, design: .rounded))
            .foregroundColor(feedback.type.color)
            .shadow(color: feedback.type.color.opacity(0.5), radius: 10)
            .scaleEffect(scale)
            .opacity(opacity)
            .offset(y: -80)
            .onAppear {
                withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) {
                    scale = 1.2
                }
                withAnimation(.easeOut(duration: 0.3).delay(0.2)) {
                    scale = 1.0
                    opacity = 0
                }
            }
    }
}

#Preview {
    RiftReactionGame(difficulty: .easy, level: 1) { score, success in
        print("Score: \(score), Success: \(success)")
    }
}
