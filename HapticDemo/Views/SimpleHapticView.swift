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
                counter += 1
            } label: {
                Text("Tap to increase: \(counter)")
            }
            .buttonStyle(.bordered)
            .sensoryFeedback(.increase, trigger: counter)
        }
    }
}

#Preview {
    SimpleHapticView()
}
