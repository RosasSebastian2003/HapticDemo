//
//  GridBackground.swift
//  HapticDemo
//
//  Created by Sebastian Rosas Maciel on 10/8/25.
//

import SwiftUI

struct GridBackground: View {
    
    var body: some View {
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
}

#Preview {
    GridBackground()
}
