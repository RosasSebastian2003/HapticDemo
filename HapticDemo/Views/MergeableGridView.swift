//
//  MergeableGridView.swift
//  HapticDemo
//
//  Created by Sebastian Rosas Maciel on 10/7/25.
//

import SwiftUI
import CoreHaptics

struct MergeableGridView: View {
    @State private var squares: [Square] = []
    @State private var draggedSquare: Square?
    @State private var dragOffset: CGSize = .zero
    @State private var hapticEngine: CHHapticEngine?
    @State private var continuousPlayer: CHHapticAdvancedPatternPlayer?
    
    var body: some View {
        ZStack {
            Color.gray.opacity(0.1)
                .ignoresSafeArea()
            
            VStack(spacing: 20) {
                Text("Drag & Merge Squares")
                    .font(.title2)
                    .bold()
                
                ZStack {
                    gridBackground
                    
                    ForEach(squares) { square in
                        squareView(square)
                    }
                }
                .frame(width: totalGridSize, height: totalGridSize)
                
                Button("Reset Grid") {
                    initializeGrid()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .onAppear {
            initializeGrid()
            setupHaptics()
        }
    }
    
    private var gridBackground: some View {
        VStack(spacing: 10) {
            ForEach(0..<4, id: \.self) { row in
                HStack(spacing: 10) {
                    ForEach(0..<4, id: \.self) { col in
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.gray.opacity(0.2))
                            .frame(width: 70, height: 70)
                    }
                }
            }
        }
    }
    
    private func squareView(_ square: Square) -> some View {
        let isDragging = draggedSquare?.id == square.id
        let offset = isDragging ? dragOffset : .zero
        
        return RoundedRectangle(cornerRadius: 12)
            .fill(colorForValue(square.value))
            .frame(width: 70, height: 70)
            .overlay(
                Text("\(square.value)")
                    .font(.title2)
                    .bold()
                    .foregroundColor(.white)
            )
            .shadow(radius: isDragging ? 8 : 2)
            .scaleEffect(isDragging ? 1.1 : 1.0)
            .position(x: square.position.x + offset.width,
                      y: square.position.y + offset.height)
            .zIndex(isDragging ? 1 : 0)
            .gesture(
                DragGesture()
                    .onChanged { value in
                        if draggedSquare == nil {
                            draggedSquare = square
                            startContinuousHaptic()
                        }
                        dragOffset = value.translation
                    }
                    .onEnded { value in
                        handleDrop(square: square, translation: value.translation)
                        stopContinuousHaptic()
                        draggedSquare = nil
                        dragOffset = .zero
                    }
            )
            .animation(.spring(response: 0.3), value: isDragging)
    }
    
    private func handleDrop(square: Square, translation: CGSize) {
        let finalPosition = CGPoint(
            x: square.position.x + translation.width,
            y: square.position.y + translation.height
        )
        
        if let targetSquare = squares.first(where: {
            $0.id != square.id && distance(from: finalPosition, to: $0.position) < 70
        }) {
            // Check if merge is allowed (both squares must be less than 64)
            if square.value >= 64 || targetSquare.value >= 64 {
                playErrorHaptic()
            } else {
                mergeSquares(source: square, target: targetSquare)
            }
        }
    }
    
    private func mergeSquares(source: Square, target: Square) {
        playSuccessHaptic()
        
        withAnimation(.spring(response: 0.4)) {
            squares.removeAll { $0.id == source.id }
            
            if let index = squares.firstIndex(where: { $0.id == target.id }) {
                squares[index].value += source.value
            }
        }
    }
    
    private func distance(from p1: CGPoint, to p2: CGPoint) -> CGFloat {
        sqrt(pow(p1.x - p2.x, 2) + pow(p1.y - p2.y, 2))
    }
    
    private var totalGridSize: CGFloat {
        CGFloat(4) * 70 + CGFloat(4 - 1) * 10
    }
    
    private func initializeGrid() {
        squares = []
        let values = [2, 4, 8, 16, 32, 64, 8, 16, 2, 4, 8, 16]
        var index = 0
        
        for row in 0..<4 {
            for col in 0..<4 {
                if index < 12 {
                    let x = CGFloat(col) * (70 + 10) + 70 / 2
                    let y = CGFloat(row) * (70 + 10) + 70 / 2
                    
                    squares.append(Square(
                        value: values[index],
                        position: CGPoint(x: x, y: y)
                    ))
                    index += 1
                }
            }
        }
    }
    
    private func colorForValue(_ value: Int) -> Color {
        switch value {
        case 0...4: return .blue
        case 5...16: return .green
        case 17...32: return .orange
        case 33...64: return .red
        default: return .purple
        }
    }
    
    // MARK: - Core Haptics
    
    private func setupHaptics() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        
        do {
            hapticEngine = try CHHapticEngine()
            try hapticEngine?.start()
        } catch {
            print("Haptic engine error: \(error)")
        }
    }
    
    private func startContinuousHaptic() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics,
              let engine = hapticEngine else { return }
        
        do {
            let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.3)
            let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
            
            let event = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [intensity, sharpness],
                relativeTime: 0,
                duration: 10
            )
            
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine.makeAdvancedPlayer(with: pattern)
            
            try player.start(atTime: CHHapticTimeImmediate)
            continuousPlayer = player
        } catch {
            print("Failed to start continuous haptic: \(error)")
        }
    }
    
    private func stopContinuousHaptic() {
        do {
            try continuousPlayer?.stop(atTime: CHHapticTimeImmediate)
            continuousPlayer = nil
        } catch {
            print("Failed to stop continuous haptic: \(error)")
        }
    }
    
    private func playSuccessHaptic() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics,
              let engine = hapticEngine else { return }
        
        do {
            let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.8)
            let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
            
            let event = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [intensity, sharpness],
                relativeTime: 0
            )
            
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            print("Failed to play success haptic: \(error)")
        }
    }
    
    private func playErrorHaptic() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics,
              let engine = hapticEngine else { return }
        
        do {
            // Create a sharp "error" pattern with multiple quick taps
            var events: [CHHapticEvent] = []
            
            for i in 0..<3 {
                let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0)
                let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0)
                
                let event = CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [intensity, sharpness],
                    relativeTime: TimeInterval(i) * 0.1
                )
                events.append(event)
            }
            
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            print("Failed to play error haptic: \(error)")
        }
    }
}

#Preview {
    MergeableGridView()
}
