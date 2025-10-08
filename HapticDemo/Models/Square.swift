//
//  Square.swift
//  HapticDemo
//
//  Created by Sebastian Rosas Maciel on 10/7/25.
//

import Foundation

struct Square: Identifiable {
    let id: UUID = UUID()
    var value: Int
    var position: CGPoint
}
