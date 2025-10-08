//
//  ContentView.swift
//  HapticDemo
//
//  Created by Sebastian Rosas Maciel on 10/7/25.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var items: [Item]

    var body: some View {
        TabView {
            Tab("Single", systemImage: "hand.tap") {
                SimpleHapticView()
            }
            
            Tab("Dragable", systemImage: "hand.pinch") {
                MergeableGridView()
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Item.self, inMemory: true)
}
