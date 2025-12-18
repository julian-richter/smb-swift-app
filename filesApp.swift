//
//  filesApp.swift
//  files
//
//  Created by Schötex IT-Solutions GmbH on 18.12.25.
//

import SwiftUI
import SwiftData

@main
struct filesApp: App {
    var sharedModelContainer: ModelContainer = {
        // Temporarily use in-memory storage to avoid SwiftData migration issues
        // TODO: Switch back to persistent storage once SwiftData issues are resolved
        let schema = Schema([
            StorageBoxCredential.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            print("Even in-memory storage failed: \(error)")
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}
