import SwiftUI

@main
struct ScrnyApp: App {
    @StateObject private var monitor = DeviceMonitor()
    
    var body: some Scene {
        MenuBarExtra {
            MainPopoverView(monitor: monitor)
                .frame(width: 340, height: 460)
        } label: {
            Image(systemName: "smartphone")
        }
        .menuBarExtraStyle(.window)
    }
}

struct MainPopoverView: View {
    @ObservedObject var monitor: DeviceMonitor
    @State private var rotationAngle: Double = 0.0
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "play.tv.fill")
                        .font(.title2)
                        .foregroundStyle(LinearGradient(colors: [.blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                    Text("Scrny")
                        .font(.title2)
                        .fontWeight(.bold)
                }
                
                Spacer()
                
                // Refresh Button
                Button(action: {
                    withAnimation(.linear(duration: 0.8)) {
                        rotationAngle += 360
                    }
                    monitor.refresh(isManual: true)
                }) {
                    Image(systemName: "arrow.clockwise")
                        .font(.body)
                        .fontWeight(.semibold)
                        .rotationEffect(.degrees(rotationAngle))
                }
                .buttonStyle(.plain)
                .disabled(monitor.isChecking)
                .help("Refresh devices")
                
                // Divider
                Text("|")
                    .foregroundColor(.secondary.opacity(0.4))
                    .padding(.horizontal, 4)
                
                // Quit Button
                Button(action: {
                    NSApplication.shared.terminate(nil)
                }) {
                    Image(systemName: "power")
                        .font(.body)
                        .fontWeight(.semibold)
                        .foregroundColor(.red.opacity(0.8))
                }
                .buttonStyle(.plain)
                .help("Quit Scrny")
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 10)
            
            Divider()
            
            // Warnings / Alert Cards
            if monitor.adbPath == nil || monitor.scrcpyPath == nil {
                VStack(spacing: 8) {
                    if monitor.adbPath == nil {
                        WarningCard(title: "ADB Not Found", actionUrl: "https://developer.android.com/tools/adb", actionText: "ADB Setup Guide")
                    }
                    if monitor.scrcpyPath == nil {
                        WarningCard(title: "scrcpy Not Found", actionUrl: "https://github.com/Genymobile/scrcpy", actionText: "scrcpy Installation")
                    }
                }
                .padding(12)
                .background(Color(NSColor.windowBackgroundColor))
            }
            
            // Main content
            ZStack {
                Color(NSColor.windowBackgroundColor)
                
                if monitor.devices.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "smartphone")
                            .font(.system(size: 36))
                            .foregroundColor(.secondary.opacity(0.8))
                        Text("No devices connected")
                            .font(.callout)
                            .foregroundColor(.secondary)
                        
                        Button(action: {
                            monitor.refresh(isManual: true)
                        }) {
                            Text("Scan again")
                                .font(.footnote)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            if !monitor.physicalDevices.isEmpty {
                                SectionHeader(title: "Physical Devices")
                                
                                ForEach(monitor.physicalDevices) { device in
                                    DeviceRowView(monitor: monitor, device: device, systemImage: "smartphone")
                                }
                            }
                            
                            if !monitor.emulators.isEmpty {
                                SectionHeader(title: "Emulators")
                                
                                ForEach(monitor.emulators) { device in
                                    DeviceRowView(monitor: monitor, device: device, systemImage: "terminal")
                                }
                            }
                        }
                        .padding(12)
                    }
                }
            }
        }
    }
}

struct SectionHeader: View {
    let title: String
    var body: some View {
        Text(title.uppercased())
            .font(.caption2)
            .fontWeight(.bold)
            .foregroundColor(.secondary)
            .padding(.leading, 4)
            .padding(.top, 4)
    }
}

struct WarningCard: View {
    let title: String
    let actionUrl: String
    let actionText: String
    
    var body: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.amber)
                .font(.title3)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.footnote)
                    .fontWeight(.bold)
                Button(action: {
                    if let url = URL(string: actionUrl) {
                        NSWorkspace.shared.open(url)
                    }
                }) {
                    Text(actionText)
                        .font(.caption)
                        .foregroundColor(.blue)
                        .underline()
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
        .padding(8)
        .background(Color.yellow.opacity(0.1))
        .cornerRadius(6)
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(Color.yellow.opacity(0.3), lineWidth: 1)
        )
    }
}

struct DeviceRowView: View {
    @ObservedObject var monitor: DeviceMonitor
    let device: DeviceMonitor.Device
    let systemImage: String
    
    @ObservedObject var options: DeviceOptions
    @State private var isExpanded: Bool = false
    
    init(monitor: DeviceMonitor, device: DeviceMonitor.Device, systemImage: String) {
        self.monitor = monitor
        self.device = device
        self.systemImage = systemImage
        self.options = monitor.options(for: device.id)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Main Card Item
            Button(action: {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                    monitor.selectedDeviceID = device.id
                }
            }) {
                HStack(spacing: 12) {
                    Image(systemName: systemImage)
                        .font(.title3)
                        .foregroundColor(monitor.selectedDeviceID == device.id ? .blue : .primary)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(device.shortName)
                            .font(.body)
                            .fontWeight(.medium)
                        Text(device.serial)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            
            // Expanded Settings Section
            if isExpanded {
                Divider()
                    .padding(.horizontal, 12)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("LAUNCH OPTIONS")
                        .font(.system(size: 9))
                        .fontWeight(.bold)
                        .foregroundColor(.secondary)
                        .padding(.top, 6)
                    
                    // Options grid
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 10) {
                        Toggle("Always on Top", isOn: $options.alwaysOnTop)
                        Toggle("Fullscreen", isOn: $options.fullscreen)
                        Toggle("Read-Only", isOn: $options.noControl)
                        Toggle("Stay Awake", isOn: $options.stayAwake)
                        Toggle("No Audio", isOn: $options.noAudio)
                        Toggle("Turn Screen Off", isOn: $options.turnScreenOff)
                    }
                    .font(.footnote)
                    .toggleStyle(CheckboxToggleStyle())
                    
                    Divider()
                        .padding(.vertical, 4)
                    
                    // Launch Button for this specific device
                    Button(action: {
                        monitor.launchScrcpy(for: device)
                    }) {
                        HStack {
                            Spacer()
                            Image(systemName: "play.fill")
                            Text("Launch \(device.shortName) now")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                        .padding(.vertical, 6)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(6)
                    }
                    .buttonStyle(.plain)
                    .padding(.bottom, 6)
                }
                .padding(.horizontal, 14)
                .background(Color(NSColor.controlBackgroundColor).opacity(0.3))
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(monitor.selectedDeviceID == device.id ? Color.blue.opacity(0.06) : Color(NSColor.controlBackgroundColor).opacity(0.3))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(monitor.selectedDeviceID == device.id ? Color.blue.opacity(0.4) : Color.gray.opacity(0.15), lineWidth: 1)
        )
    }
}

// Custom Checkbox Toggle Style to look neat and clean
struct CheckboxToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button(action: {
            configuration.isOn.toggle()
        }) {
            HStack(spacing: 6) {
                Image(systemName: configuration.isOn ? "checkmark.square.fill" : "square")
                    .foregroundColor(configuration.isOn ? .blue : .secondary)
                    .font(.body)
                configuration.label
                    .foregroundColor(.primary)
            }
        }
        .buttonStyle(.plain)
    }
}

extension Color {
    static let amber = Color(red: 217/255, green: 119/255, blue: 6/255)
}
