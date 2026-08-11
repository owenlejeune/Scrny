import SwiftUI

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
                    Text("app_title")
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
                .help(Text("help_refresh"))
                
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
                .help(Text("btn_quit"))
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 10)
            
            Divider()
            
            // Warnings / Alert Cards
            if monitor.adbPath == nil || monitor.scrcpyPath == nil {
                VStack(spacing: 8) {
                    if monitor.adbPath == nil {
                        WarningCard(title: NSLocalizedString("err_adb_not_found", comment: ""), actionUrl: "https://developer.android.com/tools/adb", actionText: NSLocalizedString("err_adb_setup_guide", comment: ""))
                    }
                    if monitor.scrcpyPath == nil {
                        WarningCard(title: NSLocalizedString("err_scrcpy_not_found", comment: ""), actionUrl: "https://github.com/Genymobile/scrcpy", actionText: NSLocalizedString("err_scrcpy_install", comment: ""))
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
                        Text("status_no_devices")
                            .font(.callout)
                            .foregroundColor(.secondary)
                        
                        Button(action: {
                            monitor.refresh(isManual: true)
                        }) {
                            Text("btn_scan_again")
                                .font(.footnote)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            if !monitor.physicalDevices.isEmpty {
                                SectionHeader(title: NSLocalizedString("section_physical", comment: ""))
                                
                                ForEach(monitor.physicalDevices) { device in
                                    DeviceRowView(monitor: monitor, device: device, systemImage: "smartphone")
                                }
                            }
                            
                            if !monitor.emulators.isEmpty {
                                SectionHeader(title: NSLocalizedString("section_emulators", comment: ""))
                                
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
