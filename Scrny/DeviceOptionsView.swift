import SwiftUI

struct DeviceOptionsView: View {
    @ObservedObject var monitor: DeviceMonitor
    let device: Device
    let onBack: () -> Void
    
    @ObservedObject var options: DeviceOptions
    
    init(monitor: DeviceMonitor, device: Device, onBack: @escaping () -> Void) {
        self.monitor = monitor
        self.device = device
        self.onBack = onBack
        self.options = monitor.options(for: device.id)
    }
    
    private var isSessionActive: Bool {
        monitor.activeSessions.contains(device.id)
    }
    
    private var canLaunch: Bool {
        device.isAvailable && monitor.scrcpyPath != nil
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Control Center-style navigation header
            HStack(spacing: 8) {
                CircularIconButton(
                    systemImage: "chevron.left",
                    size: 24,
                    iconSize: 11,
                    tint: .primary,
                    action: onBack
                )
                .keyboardShortcut(.escape, modifiers: [])
                .help(Text("help_back"))
                
                VStack(alignment: .leading, spacing: 0) {
                    Text(device.shortName)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    
                    Text(device.serial)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                
                Spacer(minLength: 4)
                
                if options.hasCustomOptions && !isSessionActive {
                    CircularIconButton(
                        systemImage: "arrow.counterclockwise",
                        size: 24,
                        iconSize: 11,
                        tint: .secondary,
                        action: {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                options.resetToDefaults()
                            }
                        }
                    )
                    .help(Text("ctx_reset_options"))
                }
            }
            .padding(.horizontal, 10)
            .padding(.top, 10)
            .padding(.bottom, 8)
            
            PopoverDivider()
            
            if isSessionActive {
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 6, height: 6)
                    Text("status_mirroring_locked")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Color.green.opacity(0.06))
                
                PopoverDivider()
            }
            
            // Display & Window group
            VStack(spacing: 0) {
                SectionHeader(title: "section_display_window")
                
                OptionToggleRow(
                    title: "opt_always_on_top",
                    systemImage: "pin",
                    isOn: $options.alwaysOnTop
                )
                
                OptionToggleRow(
                    title: "opt_fullscreen",
                    systemImage: "arrow.up.left.and.arrow.down.right",
                    isOn: $options.fullscreen
                )
                
                OptionToggleRow(
                    title: "opt_new_display",
                    systemImage: "rectangle.badge.plus",
                    isOn: $options.newDisplay.animation(.easeInOut(duration: 0.16))
                )
                
                if options.newDisplay {
                    VStack(spacing: 6) {
                        HStack(spacing: 8) {
                            Text("label_resolution")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                            
                            Spacer()
                            
                            Picker("", selection: $options.newDisplayResolutionType.animation(.easeInOut(duration: 0.15))) {
                                Text("res_default").tag("default")
                                Text("1920 × 1080").tag("1920x1080")
                                Text("1080 × 1920").tag("1080x1920")
                                Text("1280 × 720").tag("1280x720")
                                Text("720 × 1280").tag("720x1280")
                                Text("res_custom").tag("custom")
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                            .controlSize(.small)
                            .fixedSize()
                        }
                        
                        if options.newDisplayResolutionType == "custom" {
                            HStack(spacing: 6) {
                                Spacer()
                                
                                TextField("lbl_width", text: $options.newDisplayCustomWidth)
                                    .textFieldStyle(.roundedBorder)
                                    .controlSize(.small)
                                    .monospacedDigit()
                                    .multilineTextAlignment(.trailing)
                                    .frame(width: 68)
                                
                                Text("×")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(.secondary)
                                
                                TextField("lbl_height", text: $options.newDisplayCustomHeight)
                                    .textFieldStyle(.roundedBorder)
                                    .controlSize(.small)
                                    .monospacedDigit()
                                    .multilineTextAlignment(.trailing)
                                    .frame(width: 68)
                            }
                            .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                    .padding(.leading, 36)
                    .padding(.trailing, 14)
                    .padding(.top, 2)
                    .padding(.bottom, 6)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .padding(.bottom, 4)
            .disabled(isSessionActive)
            .opacity(isSessionActive ? 0.55 : 1.0)
            
            PopoverDivider()
            
            // Device & Audio group
            VStack(spacing: 0) {
                SectionHeader(title: "section_device_audio")
                
                OptionToggleRow(
                    title: "opt_stay_awake",
                    systemImage: "bolt",
                    isOn: $options.stayAwake
                )
                
                OptionToggleRow(
                    title: "opt_turn_screen_off",
                    systemImage: "moon",
                    isOn: $options.turnScreenOff
                )
                
                OptionToggleRow(
                    title: "opt_read_only",
                    systemImage: "eye",
                    isOn: $options.noControl
                )
                
                OptionToggleRow(
                    title: "opt_no_audio",
                    systemImage: "speaker.slash",
                    isOn: $options.noAudio
                )
            }
            .padding(.bottom, 6)
            .disabled(isSessionActive)
            .opacity(isSessionActive ? 0.55 : 1.0)
            
            PopoverDivider()
            
            // Primary session action footer
            VStack(spacing: 0) {
                if isSessionActive {
                    Button(action: {
                        monitor.stopScrcpy(for: device)
                    }) {
                        Label("ctx_stop_mirroring", systemImage: "stop.fill")
                            .font(.system(size: 12.5, weight: .medium))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.regular)
                    .tint(.red)
                } else {
                    Button(action: {
                        monitor.launchScrcpy(for: device)
                    }) {
                        Label(
                            String(format: NSLocalizedString("btn_mirror_device", comment: ""), device.shortName),
                            systemImage: "play.fill"
                        )
                        .font(.system(size: 12.5, weight: .medium))
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.regular)
                    .disabled(!canLaunch)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
    }
}

private struct OptionToggleRow: View {
    let title: LocalizedStringKey
    let systemImage: String
    @Binding var isOn: Bool
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 16, alignment: .center)
            
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(.primary)
                .lineLimit(1)
            
            Spacer(minLength: 8)
            
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 5)
    }
}
