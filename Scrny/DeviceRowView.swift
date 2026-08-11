import SwiftUI

struct DeviceRowView: View {
    @ObservedObject var monitor: DeviceMonitor
    let device: Device
    let systemImage: String
    
    @ObservedObject var options: DeviceOptions
    @State private var isExpanded: Bool = false
    
    init(monitor: DeviceMonitor, device: Device, systemImage: String) {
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
                    Text("header_launch_options")
                        .font(.system(size: 9))
                        .fontWeight(.bold)
                        .foregroundColor(.secondary)
                        .padding(.top, 6)
                    
                    // Options grid
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 10) {
                        Toggle("opt_always_on_top", isOn: $options.alwaysOnTop)
                        Toggle("opt_fullscreen", isOn: $options.fullscreen)
                        Toggle("opt_read_only", isOn: $options.noControl)
                        Toggle("opt_stay_awake", isOn: $options.stayAwake)
                        Toggle("opt_no_audio", isOn: $options.noAudio)
                        Toggle("opt_turn_screen_off", isOn: $options.turnScreenOff)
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
                            Text(String(format: NSLocalizedString("btn_launch_device_now", comment: ""), device.shortName))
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
