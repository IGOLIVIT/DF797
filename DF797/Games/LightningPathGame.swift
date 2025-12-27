import SwiftUI
import Combine

struct LightningPathGame: View {
    let difficulty: Difficulty
    let level: Int
    let onComplete: (Int, Bool) -> Void
    
    @State private var orbPosition: CGPoint = .zero
    @State private var obstacles: [Obstacle] = []
    @State private var pathSegments: [PathSegment] = []
    @State private var score = 0
    @State private var gameActive = false
    @State private var countdown = 3
    @State private var gameTime: Double = 0
    @State private var maxGameTime: Double = 30
    @State private var lives = 3
    @State private var glowIntensity: CGFloat = 0.5
    @State private var hitObstacle = false
    @State private var reachedGoal = false
    @State private var gameSize: CGSize = .zero
    
    private let timer = Timer.publish(every: 0.016, on: .main, in: .common).autoconnect()
    private let countdownTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    private var speed: CGFloat {
        CGFloat(1.5 + (Double(level) * 0.3)) * CGFloat(difficulty.speedMultiplier)
    }
    
    private var obstacleCount: Int {
        3 + level + (difficulty == .easy ? 0 : (difficulty == .medium ? 2 : 4))
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background
                Color("PrimaryBackground")
                    .ignoresSafeArea()
                
                // Background grid
                gridBackground(in: geometry.size)
                
                // Path segments (guide lines)
                ForEach(pathSegments) { segment in
                    PathSegmentView(segment: segment)
                }
                
                // Goal zone
                goalZone(in: geometry.size)
                
                // Obstacles
                ForEach(obstacles) { obstacle in
                    ObstacleView(obstacle: obstacle, speed: speed)
                }
                
                // Orb
                if gameActive || countdown == 0 {
                    orbView
                        .position(orbPosition)
                }
                
                // Hit effect
                if hitObstacle {
                    Circle()
                        .fill(Color.red.opacity(0.3))
                        .frame(width: 100, height: 100)
                        .position(orbPosition)
                        .transition(.opacity)
                }
                
                // UI overlay
                VStack {
                    gameHUD
                    Spacer()
                }
                
                // Countdown overlay
                if countdown > 0 {
                    countdownOverlay
                }
            }
            .onAppear {
                gameSize = geometry.size
                setupGame(in: geometry.size)
            }
            .onReceive(countdownTimer) { _ in
                if countdown > 0 {
                    countdown -= 1
                    if countdown == 0 {
                        gameActive = true
                    }
                }
            }
            .onReceive(timer) { _ in
                if gameActive && !reachedGoal {
                    updateGame(in: gameSize)
                }
            }
            .gesture(
                DragGesture()
                    .onChanged { value in
                        if gameActive && !hitObstacle {
                            moveOrb(to: value.location, in: gameSize)
                        }
                    }
            )
        }
    }
    
    private func gridBackground(in size: CGSize) -> some View {
        Canvas { context, canvasSize in
            let gridSpacing: CGFloat = 30
            let accentColor = Color(red: 0.18, green: 0.29, blue: 0.498)
            
            for x in stride(from: 0, to: canvasSize.width, by: gridSpacing) {
                var path = Path()
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: canvasSize.height))
                context.stroke(path, with: .color(accentColor.opacity(0.1)), lineWidth: 0.5)
            }
            
            for y in stride(from: 0, to: canvasSize.height, by: gridSpacing) {
                var path = Path()
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: canvasSize.width, y: y))
                context.stroke(path, with: .color(accentColor.opacity(0.1)), lineWidth: 0.5)
            }
        }
    }
    
    private func goalZone(in size: CGSize) -> some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(
                LinearGradient(
                    colors: [Color("PrimaryAccent").opacity(0.3), Color("PrimaryAccent").opacity(0.1)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color("PrimaryAccent"), lineWidth: 2)
            )
            .frame(width: size.width - 40, height: 60)
            .position(x: size.width / 2, y: 80)
    }
    
    private var orbView: some View {
        ZStack {
            // Outer glow
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color("PrimaryAccent").opacity(0.5), .clear],
                        center: .center,
                        startRadius: 10,
                        endRadius: 35
                    )
                )
                .frame(width: 70, height: 70)
                .opacity(glowIntensity)
            
            // Inner orb
            Circle()
                .fill(
                    RadialGradient(
                        colors: [.white, Color("PrimaryAccent")],
                        center: .center,
                        startRadius: 2,
                        endRadius: 15
                    )
                )
                .frame(width: 30, height: 30)
                .shadow(color: Color("PrimaryAccent"), radius: 10)
        }
    }
    
    private var gameHUD: some View {
        HStack {
            // Lives
            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { i in
                    Image(systemName: i < lives ? "heart.fill" : "heart")
                        .font(.system(size: 18))
                        .foregroundColor(i < lives ? Color("PrimaryAccent") : .gray.opacity(0.5))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.black.opacity(0.5))
            .cornerRadius(20)
            
            Spacer()
            
            // Score
            HStack(spacing: 6) {
                Image(systemName: "bolt.fill")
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
        .padding(.top, 60)
    }
    
    private var countdownOverlay: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
            
            VStack(spacing: 20) {
                Text("Guide the Orb")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(.white.opacity(0.7))
                
                Text("\(countdown)")
                    .font(.system(size: 120, weight: .bold, design: .rounded))
                    .foregroundColor(Color("PrimaryAccent"))
                    .shadow(color: Color("PrimaryAccent").opacity(0.5), radius: 20)
            }
        }
    }
    
    private func setupGame(in size: CGSize) {
        orbPosition = CGPoint(x: size.width / 2, y: size.height - 100)
        generateObstacles(in: size)
        generatePath(in: size)
        maxGameTime = Double(20 + level * 5)
    }
    
    private func generateObstacles(in size: CGSize) {
        obstacles = []
        let safeZoneTop: CGFloat = 140
        let safeZoneBottom: CGFloat = 150
        let playableHeight = size.height - safeZoneTop - safeZoneBottom
        
        guard playableHeight > 0 && obstacleCount > 0 else { return }
        
        for i in 0..<obstacleCount {
            let y = safeZoneTop + (playableHeight / CGFloat(obstacleCount)) * CGFloat(i) + CGFloat.random(in: -20...20)
            let width = CGFloat.random(in: 60...120)
            let x = CGFloat.random(in: 40...(max(60, size.width - 40)))
            
            let movementType: MovementType
            if difficulty == .easy {
                movementType = Bool.random() ? .stationary : .horizontal
            } else if difficulty == .medium {
                movementType = [.stationary, .horizontal, .horizontal][Int.random(in: 0...2)]
            } else {
                movementType = [.horizontal, .horizontal, .vertical][Int.random(in: 0...2)]
            }
            
            obstacles.append(Obstacle(
                id: i,
                initialPosition: CGPoint(x: x, y: y),
                position: CGPoint(x: x, y: y),
                size: CGSize(width: width, height: 20),
                movementType: movementType,
                movementRange: CGFloat.random(in: 50...100),
                phase: Double.random(in: 0...(.pi * 2))
            ))
        }
    }
    
    private func generatePath(in size: CGSize) {
        pathSegments = []
        let segmentCount = 5
        let segmentHeight = (size.height - 200) / CGFloat(segmentCount)
        
        for i in 0..<segmentCount {
            let y = size.height - 100 - (segmentHeight * CGFloat(i + 1))
            pathSegments.append(PathSegment(
                id: i,
                startY: y + segmentHeight,
                endY: y,
                xOffset: CGFloat.random(in: -50...50)
            ))
        }
    }
    
    private func moveOrb(to position: CGPoint, in size: CGSize) {
        let padding: CGFloat = 20
        let newX = min(max(position.x, padding), size.width - padding)
        let newY = min(max(position.y, padding), size.height - padding)
        
        // Score for moving up (check before updating position)
        if newY < orbPosition.y {
            score += 1
        }
        
        withAnimation(.interactiveSpring(response: 0.1, dampingFraction: 0.8)) {
            orbPosition = CGPoint(x: newX, y: newY)
        }
    }
    
    private func updateGame(in size: CGSize) {
        gameTime += 0.016
        
        // Animate glow
        glowIntensity = 0.5 + 0.3 * CGFloat(sin(gameTime * 4))
        
        // Update obstacles
        for i in obstacles.indices {
            obstacles[i].update(time: gameTime, speed: speed, bounds: size)
        }
        
        // Check collisions
        checkCollisions(in: size)
        
        // Check goal
        if orbPosition.y < 110 && !reachedGoal {
            reachedGoal = true
            gameActive = false
            let finalScore = score + Int(max(0, maxGameTime - gameTime) * 10)
            onComplete(finalScore, true)
            return
        }
        
        // Check time
        if gameTime >= maxGameTime {
            gameActive = false
            onComplete(score, false)
            return
        }
        
        // Check lives
        if lives <= 0 {
            gameActive = false
            onComplete(score, false)
        }
    }
    
    private func checkCollisions(in size: CGSize) {
        let orbRadius: CGFloat = 15
        
        for obstacle in obstacles {
            let obstacleRect = CGRect(
                x: obstacle.position.x - obstacle.size.width / 2,
                y: obstacle.position.y - obstacle.size.height / 2,
                width: obstacle.size.width,
                height: obstacle.size.height
            )
            
            let expandedRect = obstacleRect.insetBy(dx: -orbRadius, dy: -orbRadius)
            
            if expandedRect.contains(orbPosition) && !hitObstacle {
                hitObstacle = true
                lives -= 1
                score = max(0, score - 50)
                
                // Visual feedback
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    hitObstacle = false
                }
                
                // Push orb away
                let pushY = orbPosition.y + 50
                withAnimation(.spring(response: 0.3)) {
                    orbPosition.y = min(pushY, size.height - 100)
                }
                
                break
            }
        }
    }
}

struct Obstacle: Identifiable {
    let id: Int
    let initialPosition: CGPoint
    var position: CGPoint
    let size: CGSize
    let movementType: MovementType
    let movementRange: CGFloat
    let phase: Double
    
    mutating func update(time: Double, speed: CGFloat, bounds: CGSize) {
        switch movementType {
        case .stationary:
            break
        case .horizontal:
            let offset = sin(time * Double(speed) + phase) * Double(movementRange / 2)
            position.x = initialPosition.x + CGFloat(offset)
            position.x = min(max(position.x, size.width / 2), bounds.width - size.width / 2)
        case .vertical:
            let offset = sin(time * Double(speed) * 0.5 + phase) * Double(movementRange / 4)
            position.y = initialPosition.y + CGFloat(offset)
        }
    }
}

enum MovementType {
    case stationary
    case horizontal
    case vertical
}

struct PathSegment: Identifiable {
    let id: Int
    let startY: CGFloat
    let endY: CGFloat
    let xOffset: CGFloat
}

struct ObstacleView: View {
    let obstacle: Obstacle
    let speed: CGFloat
    
    var body: some View {
        RoundedRectangle(cornerRadius: 6)
            .fill(
                LinearGradient(
                    colors: [Color("SecondaryAccent"), Color("SecondaryAccent").opacity(0.6)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color("SecondaryAccent").opacity(0.8), lineWidth: 1)
            )
            .frame(width: obstacle.size.width, height: obstacle.size.height)
            .shadow(color: Color("SecondaryAccent").opacity(0.4), radius: 8)
            .position(obstacle.position)
    }
}

struct PathSegmentView: View {
    let segment: PathSegment
    
    var body: some View {
        GeometryReader { geo in
            Path { path in
                let centerX = geo.size.width / 2 + segment.xOffset
                path.move(to: CGPoint(x: centerX - 40, y: segment.startY))
                path.addLine(to: CGPoint(x: centerX - 40, y: segment.endY))
                path.move(to: CGPoint(x: centerX + 40, y: segment.startY))
                path.addLine(to: CGPoint(x: centerX + 40, y: segment.endY))
            }
            .stroke(
                Color("PrimaryAccent").opacity(0.15),
                style: StrokeStyle(lineWidth: 2, dash: [8, 8])
            )
        }
    }
}

#Preview {
    LightningPathGame(difficulty: .easy, level: 1) { score, success in
        print("Score: \(score), Success: \(success)")
    }
}
