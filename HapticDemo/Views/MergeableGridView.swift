//
//  MergeableGridView.swift
//  HapticDemo
//
//  Created by Sebastian Rosas Maciel on 10/7/25.
//

// This view demonstrates Core Haptics combined with a drag-and-merge grid UI.

import SwiftUI
import CoreHaptics

// A SwiftUI view that shows a 4x4 grid of squares you can drag to merge, with haptic feedback.
struct MergeableGridView: View {
    @State private var squares: [Square] = [] // The list of squares currently on the grid.
    @State private var draggedSquare: Square? // The square the user is currently dragging (if any).
    @State private var dragOffset: CGSize = .zero // The live translation from the drag gesture.
    @State private var hapticEngine: CHHapticEngine? // Core Haptics engine used to play patterns.
    @State private var continuousPlayer: CHHapticAdvancedPatternPlayer? // Player used for the continuous drag haptic.
    
    var body: some View {
        // Main layout: a title, the grid, and a reset button.
        ZStack {
            // Subtle background color.
            Color.gray.opacity(0.1)
                .ignoresSafeArea()
            
            // Vertical stack for title, grid, and controls.
            VStack(spacing: 20) {
                Text("Drag & Merge Squares")
                    .font(.title2)
                    .bold()
                
                // The grid area: background cells + positioned square views.
                ZStack {
                    gridBackground
                    
                    // Render each square as a draggable view.
                    ForEach(self.squares) { square in
                        self.squareView(square)
                    }
                }
                .frame(width: self.totalGridSize, height: self.totalGridSize) // Fix the grid to 4x4 measured size.
                
                // Reset the board to initial positions and values.
                Button("Reset Grid") {
                    self.initializeGrid()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .onAppear {
            // Prepare the grid and the haptic engine when the view appears.
            self.initializeGrid() // Place squares on the grid.
            self.setupHaptics()   // Start the Core Haptics engine.
        }
    }
    
    // Draws a 4x4 rounded rectangle background to show the grid cells.
    private var gridBackground: some View {
        // 4 rows x 4 columns with spacing to match square sizes.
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
    
    // Builds a draggable square view for the given model, including drag gestures and haptics.
    private func squareView(_ square: Square) -> some View {
        // Track whether this is the square currently being dragged.
        let isDragging = self.draggedSquare?.id == square.id
        let offset = isDragging ? self.dragOffset : .zero
        
        return RoundedRectangle(cornerRadius: 12)
            .fill(self.colorForValue(square.value)) // Color encodes the square's value.
            // Show the numeric value on top.
            .overlay(
                Text("\(square.value)")
                    .font(.title2)
                    .bold()
                    .foregroundColor(.white)
            )
            .shadow(radius: isDragging ? 8 : 2) // Lift the square visually when dragging.
            .scaleEffect(isDragging ? 1.1 : 1.0) // Slightly enlarge during drag.
            // Absolute positioning within the grid area, plus live drag offset.
            .position(x: square.position.x + offset.width,
                      y: square.position.y + offset.height)
            .zIndex(isDragging ? 1 : 0) // Ensure dragged square stays above others.
            .gesture(
                DragGesture()
                    // Start continuous haptic on first drag update and track movement.
                    .onChanged { value in
                        // If this is the first onChanged call, mark this as the dragged square.
                        if self.draggedSquare == nil {
                            self.draggedSquare = square
                            self.startContinuousHaptic() // Begin a low-intensity continuous haptic.
                        }
                        dragOffset = value.translation // Update UI offset to follow the finger.
                    }
                    // On drop: attempt merge, stop haptic, and reset drag state.
                    .onEnded { value in
                        self.handleDrop(square: square, translation: value.translation) // Decide whether we should merge with a nearby square.
                        self.stopContinuousHaptic() // Stop the continuous feedback.
                        self.draggedSquare = nil
                        self.dragOffset = .zero
                    }
            )
            .animation(.spring(response: 0.3), value: isDragging)
    }
    
    // Determine final drop location and whether a merge should occur.
    private func handleDrop(square: Square, translation: CGSize) {
        let finalPosition = CGPoint(
            x: square.position.x + translation.width,
            y: square.position.y + translation.height
        )
        
        // Find a nearby square within ~one cell to consider merging.
        if let targetSquare = self.squares.first(where: {
            $0.id != square.id && self.distance(from: finalPosition, to: $0.position) < 70
        }) {
            // Check if merge is allowed (both squares must be less than 64)
            if square.value >= 64 || targetSquare.value >= 64 { // Prevent merging when either square is 64 or above.
                self.playErrorHaptic()
            } else {
                self.mergeSquares(source: square, target: targetSquare)
            }
        }
    }
    
    // Merge two squares: remove the source and add its value to the target, with success haptic.
    private func mergeSquares(source: Square, target: Square) {
        self.playSuccessHaptic()
        
        // Animate the removal and value update for a smooth effect.
        withAnimation(.spring(response: 0.4)) {
            self.squares.removeAll { $0.id == source.id }
            
            if let index = self.squares.firstIndex(where: { $0.id == target.id }) {
                self.squares[index].value += source.value
            }
        }
    }
    
    // Utility: Euclidean distance between two points.
    private func distance(from p1: CGPoint, to p2: CGPoint) -> CGFloat {
        sqrt(pow(p1.x - p2.x, 2) + pow(p1.y - p2.y, 2))
    }
    
    // Total size of the grid area based on 4 cells and spacing.
    private var totalGridSize: CGFloat {
        CGFloat(4) * 70 + CGFloat(4 - 1) * 10
    }
    
    // Populate the grid with initial squares, positions, and values.
    private func initializeGrid() {
        self.squares = []
        
        // Initial values used to fill the first 12 cells.
        let values = [2, 4, 8, 16, 32, 64, 8, 16, 2, 4, 8, 16]
        var index = 0
        
        for row in 0..<4 {
            for col in 0..<4 {
                if index < 12 {
                    // Compute the center position for each cell.
                    let x = CGFloat(col) * (70 + 10) + 70 / 2
                    let y = CGFloat(row) * (70 + 10) + 70 / 2
                    
                    self.squares.append(Square(
                        value: values[index],
                        position: CGPoint(x: x, y: y)
                    ))
                    index += 1
                }
            }
        }
    }
    
    // Map a value range to a color for quick visual grouping.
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
    
    // Create and start a CHHapticEngine if the device supports haptics.
    private func setupHaptics() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        
        do {
            // Allocate the engine.
            self.hapticEngine = try CHHapticEngine()
            // Start it now to reduce latency on first play.
            try self.hapticEngine?.start()
        } catch {
            print("Haptic engine error: \(error)")
        }
    }
    
    // Begin a low, continuous haptic used while dragging a square.
    private func startContinuousHaptic() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics,
              let engine = self.hapticEngine else { return }
        
        do {
            // Tune the feel: lower intensity and medium sharpness.
            let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.3)
            let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
            
            // Single long continuous event (duration capped later by stop).
            let event = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [intensity, sharpness],
                relativeTime: 0,
                duration: 10
            )
            
            // Build a pattern and create an advanced player so we can stop it precisely.
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine.makeAdvancedPlayer(with: pattern)
            
            try player.start(atTime: CHHapticTimeImmediate)
            // Start immediately.
            self.continuousPlayer = player
        } catch {
            print("Failed to start continuous haptic: \(error)")
        }
    }
    
    // Stop the continuous haptic immediately.
    private func stopContinuousHaptic() {
        do {
            try self.continuousPlayer?.stop(atTime: CHHapticTimeImmediate)
            self.continuousPlayer = nil
        } catch {
            print("Failed to stop continuous haptic: \(error)")
        }
    }
    
    // Play a single, stronger transient to indicate a successful merge.
    private func playSuccessHaptic() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics,
              let engine = self.hapticEngine else { return }
        
        do {
            // High intensity with medium sharpness feels like a solid tap.
            let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.8)
            let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
            
            // One transient event at time 0.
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
    
    // Play a quick triple-tap pattern to indicate an invalid action.
    private func playErrorHaptic() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics,
              let engine = self.hapticEngine else { return }
        
        do {
            // Three fast, sharp transients spaced 0.1s apart.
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

// Preview for SwiftUI canvas.
#Preview {
    MergeableGridView()
}
