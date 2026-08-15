//
//  CleanerItem.swift
//  MacCleaner
//

import Foundation

struct CleanerItem: Identifiable, Hashable {
    let id: UUID
    let name: String
    let size: Int64
    let path: URL
    
    init(id: UUID = UUID(), name: String, size: Int64, path: URL) {
        self.id = id
        self.name = name
        self.size = size
        self.path = path
    }
}
