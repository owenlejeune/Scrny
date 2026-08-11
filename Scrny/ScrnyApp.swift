//
//  ScrnyApp.swift
//  Scrny
//
//  Created by Owen LeJeune on 2026-08-10.
//

import SwiftUI

@main
struct ScrnyApp: App {
    @StateObject private var monitor = DeviceMonitor()
    
    var body: some Scene {
        MenuBarExtra("Scrny", systemImage: "globe") {
            if monitor.adbPath == nil {
                Text("ADB Not Found")
                Button("ADB Setup Instructions...") {
                    if let url = URL(string: "https://developer.android.com/tools/adb") {
                        NSWorkspace.shared.open(url)
                    }
                }
            }
            
            if monitor.scrcpyPath == nil {
                Text("scrcpy Not Found")
                Button("scrcpy Setup Instructions...") {
                    if let url = URL(string: "https://github.com/Genymobile/scrcpy") {
                        NSWorkspace.shared.open(url)
                    }
                }
            }
            
            if monitor.adbPath != nil {
                if monitor.scrcpyPath == nil {
                    Divider()
                }
                
                if monitor.devices.isEmpty {
                    Text("No devices found")
                } else {
                    if !monitor.physicalDevices.isEmpty {
                        Text("Physical Devices:")
                        ForEach(monitor.physicalDevices) { device in
                            Label(device.displayName, systemImage: "smartphone")
                        }
                    }
                    
                    if !monitor.physicalDevices.isEmpty && !monitor.emulators.isEmpty {
                        Divider()
                    }
                    
                    if !monitor.emulators.isEmpty {
                        Text("Emulators:")
                        ForEach(monitor.emulators) { device in
                            Label(device.displayName, systemImage: "terminal")
                        }
                    }
                }
            }
            
            Divider()
            
            Button(monitor.isChecking ? "Refreshing..." : "Refresh") {
                monitor.refresh()
            }
            .disabled(monitor.isChecking)
            
            Divider()
            
            Button("Quit Scrny") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }
}
