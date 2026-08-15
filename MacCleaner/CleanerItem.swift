//
//  CleanerItem.swift
//  MacCleaner
//

import Foundation

struct CleanerItem: Identifiable, Hashable, Sendable {
    var id: UUID = UUID()
    let name: String
    let size: Int64
    let path: URL
    let dateModified: Date
    let dateCreated: Date
}
