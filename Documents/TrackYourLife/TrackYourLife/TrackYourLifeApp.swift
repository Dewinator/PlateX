//
//  TrackYourLifeApp.swift
//  TrackYourLife
//
//  Created by Enrico Becker on 21.07.25.
//

import SwiftUI
import SwiftData

@main
struct TrackYourLifeApp: App {
    
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Project.self,
            Category.self,
            WeeklyQuota.self,
            TimeEntry.self
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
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
