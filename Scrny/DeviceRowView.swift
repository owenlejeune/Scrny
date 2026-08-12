import SwiftUI

struct DeviceRowView: View {
    @ObservedObject var monitor: DeviceMonitor
    let device: Device
    let systemImage: String
    
    @ObservedObject var options: DeviceOptions
    @State private var isExpanded: Bool = false
    @State private var isHovering = false
    
    init(monitor: DeviceMonitor, device: Device, systemImage: String) {
        self.monitor = monitor
        self.device = device
        self.systemImage = systemImage
        self.options = monitor.options(for: device.id)
    }
    
    var body: some View {
        let isSessionActive = monitor.activeSessions.contains(device.id)
        
        VStack(spacing: 0) {
            // Main Card Item
            Button(action: {
                withAnimation(.easeInOut(duration: 0.15)) {
                    isExpanded.toggle()
                    monitor.selectedDeviceID = device.id
                }
            }) {
                HStack(spacing: 12) {
                    Image(systemName: systemImage)
                        .font(.title3)
                        .foregroundColor(monitor.selectedDeviceID == device.id ? .accentColor : .primary)
                    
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
                        Toggle("opt_new_display", isOn: $options.newDisplay)
                    }
                    .font(.footnote)
                    .toggleStyle(.checkbox)
                    .disabled(isSessionActive)
                    
                    if options.newDisplay {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                Text("label_resolution")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                
                                Picker("", selection: $options.newDisplayResolutionType) {
                                    Text("res_default").tag("default")
                                    Text("1920 x 1080").tag("1920x1080")
                                    Text("1080 x 1920").tag("1080x1920")
                                    Text("1280 x 720").tag("1280x720")
                                    Text("720 x 1280").tag("720x1280")
                                    Text("res_custom").tag("custom")
                                }
                                .labelsHidden()
                                .frame(width: 140)
                            }
                            
                            if options.newDisplayResolutionType == "custom" {
                                HStack(spacing: 6) {
                                    TextField("lbl_width", text: $options.newDisplayCustomWidth)
                                        .textFieldStyle(.roundedBorder)
                                        .frame(width: 70)
                                    Text("x")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    TextField("lbl_height", text: $options.newDisplayCustomHeight)
                                        .textFieldStyle(.roundedBorder)
                                        .frame(width: 70)
                                }
                                .padding(.leading, 70)
                            }
                        }
                        .padding(.top, 4)
                        .padding(.leading, 12)
                        .disabled(isSessionActive)
                    }
                    
                    Divider()
                        .padding(.vertical, 4)
                    
                    if isSessionActive {
                        // Stop Button for this specific device
                        Button(action: {
                            monitor.stopScrcpy(for: device)
                        }) {
                            HStack {
                                Spacer()
                                Image(systemName: "stop.fill")
                                Text(String(format: NSLocalizedString("btn_stop_device_now", comment: ""), device.shortName))
                                    .fontWeight(.semibold)
                                Spacer()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.regular)
                        .tint(.red)
                        .padding(.bottom, 6)
                    } else {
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
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.regular)
                        .padding(.bottom, 6)
                    }
                }
                .padding(.horizontal, 14)
                .background(Color(NSColor.controlBackgroundColor).opacity(0.15))
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(monitor.selectedDeviceID == device.id ?
                      Color.accentColor.opacity(0.12) :
                      (isHovering ? Color(NSColor.controlColor).opacity(0.6) : Color(NSColor.controlBackgroundColor).opacity(0.15)))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(monitor.selectedDeviceID == device.id ?
                        Color.accentColor.opacity(0.5) :
                        Color.secondary.opacity(0.15), lineWidth: 1)
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.1)) {
                isHovering = hovering
            }
        }
    }
}
