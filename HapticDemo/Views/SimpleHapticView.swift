//
//  SimpleHapticView.swift
//  HapticDemo
//
//  Created by Sebastian Rosas Maciel on 10/7/25.
//

import SwiftUI

struct SimpleHapticView: View {
    @State private var counter: Int = 0
    
    var body: some View {
        VStack {
            Button {
                self.counter += 1
            } label: {
                Text("Tap to increase: \(self.counter)")
            }
            .buttonStyle(.bordered)
            .sensoryFeedback(.increase, trigger: self.counter)
            // Haptics for weight or texture
//            .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.5), trigger: counter)
//            .sensoryFeedback(.impact(flexibility: .heavy, intensity: 0.5), trigger: counter)
        }
    }
}

#Preview {
    SimpleHapticView()
}
