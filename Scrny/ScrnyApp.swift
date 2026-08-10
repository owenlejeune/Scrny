//
//  ScrnyApp.swift
//  Scrny
//
//  Created by Owen LeJeune on 2026-08-10.
//

import SwiftUI

@main
struct ScrnyApp: App {
    var body: some Scene {
        MenuBarExtra("Scrny", systemImage: "globe") {
            Button("Hello, World!") {
                // Simple interaction placeholder
            }
            Divider()
            Button("Quit Scrny") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }
}
