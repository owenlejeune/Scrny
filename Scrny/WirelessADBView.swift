import SwiftUI

struct WirelessADBView: View {
    @ObservedObject var monitor: DeviceMonitor
    let onBack: () -> Void
    
    private enum Mode: Int {
        case connect = 0
        case pair = 1
    }
    
    @State private var mode: Mode = .connect
    @State private var connectHost = ""
    @State private var connectPort = "5555"
    @State private var pairAddress = ""
    @State private var pairCode = ""
    @State private var statusMessage: String? = nil
    @State private var statusIsError = false
    @FocusState private var focusedField: Field?
    
    private enum Field {
        case connectHost
        case pairAddress
    }
    
    private var resolvedConnectAddress: String {
        let host = connectHost.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !host.isEmpty else { return "" }
        if host.contains(":") {
            return host
        }
        let port = connectPort.trimmingCharacters(in: .whitespacesAndNewlines)
        return port.isEmpty ? "\(host):5555" : "\(host):\(port)"
    }
    
    private var canSubmitConnect: Bool {
        !resolvedConnectAddress.isEmpty && !monitor.isWirelessActionInProgress && monitor.adbPath != nil
    }
    
    private var canSubmitPair: Bool {
        let addr = pairAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        let code = pairCode.trimmingCharacters(in: .whitespacesAndNewlines)
        return !addr.isEmpty && addr.contains(":") && !code.isEmpty && !monitor.isWirelessActionInProgress && monitor.adbPath != nil
    }
    
    var body: some View {
        VStack(spacing: 0) {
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
                
                Text("wireless_title")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.primary)
                
                Spacer()
                
                if monitor.isWirelessActionInProgress {
                    ProgressView()
                        .controlSize(.mini)
                        .frame(width: 24, height: 24)
                }
            }
            .padding(.horizontal, 10)
            .padding(.top, 10)
            .padding(.bottom, 8)
            
            PopoverDivider()
            
            Picker("", selection: $mode.animation(.easeInOut(duration: 0.15))) {
                Text("wireless_tab_connect").tag(Mode.connect)
                Text("wireless_tab_pair").tag(Mode.pair)
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .controlSize(.small)
            .padding(.horizontal, 14)
            .padding(.top, 10)
            .padding(.bottom, 8)
            
            if let statusMessage {
                HStack(spacing: 6) {
                    Image(systemName: statusIsError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                        .font(.system(size: 11.5))
                        .foregroundStyle(statusIsError ? Color.orange : Color.green)
                    
                    Text(statusMessage)
                        .font(.system(size: 11))
                        .foregroundStyle(.primary)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                    
                    Spacer(minLength: 4)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill((statusIsError ? Color.orange : Color.green).opacity(0.08))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder((statusIsError ? Color.orange : Color.green).opacity(0.2), lineWidth: 0.5)
                )
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
                .transition(.opacity)
            }
            
            if mode == .connect {
                connectFormView
                    .transition(.opacity)
            } else {
                pairFormView
                    .transition(.opacity)
            }
            
            if mode == .connect && !monitor.recentWirelessEndpoints.isEmpty {
                PopoverDivider()
                
                VStack(alignment: .leading, spacing: 2) {
                    SectionHeader(title: "section_recent_wireless")
                    
                    ForEach(monitor.recentWirelessEndpoints) { endpoint in
                        RecentWirelessRow(
                            endpoint: endpoint,
                            isDisabled: monitor.isWirelessActionInProgress || monitor.adbPath == nil,
                            onConnect: {
                                statusMessage = nil
                                monitor.connectWireless(address: endpoint.address, name: endpoint.name) { success, message in
                                    withAnimation(.easeInOut(duration: 0.15)) {
                                        statusIsError = !success
                                        statusMessage = message
                                    }
                                    if success {
                                        onBack()
                                    }
                                }
                            },
                            onRemove: {
                                withAnimation(.easeInOut(duration: 0.15)) {
                                    monitor.removeRecentWirelessEndpoint(endpoint.address)
                                }
                            }
                        )
                    }
                }
                .padding(.bottom, 8)
            }
        }
        .onAppear {
            focusedField = .connectHost
        }
        .onChange(of: mode) { _, newMode in
            focusedField = newMode == .connect ? .connectHost : .pairAddress
        }
    }
    
    private var connectFormView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("wireless_ip_label")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    
                    TextField("wireless_ip_placeholder", text: $connectHost)
                        .textFieldStyle(.roundedBorder)
                        .controlSize(.small)
                        .font(.system(size: 12, design: .monospaced))
                        .focused($focusedField, equals: .connectHost)
                        .onSubmit {
                            submitConnect()
                        }
                }
                
                if !connectHost.contains(":") {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("wireless_port_label")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                        
                        TextField("wireless_port_placeholder", text: $connectPort)
                            .textFieldStyle(.roundedBorder)
                            .controlSize(.small)
                            .font(.system(size: 12, design: .monospaced))
                            .frame(width: 68)
                            .onSubmit {
                                submitConnect()
                            }
                    }
                }
            }
            
            Button(action: submitConnect) {
                Label("btn_connect", systemImage: "wifi")
                    .font(.system(size: 12, weight: .medium))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.regular)
            .disabled(!canSubmitConnect)
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 12)
    }
    
    private var pairFormView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("wireless_pair_hint")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            
            VStack(alignment: .leading, spacing: 3) {
                Text("wireless_pair_address_label")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                
                TextField("wireless_pair_address_placeholder", text: $pairAddress)
                    .textFieldStyle(.roundedBorder)
                    .controlSize(.small)
                    .font(.system(size: 12, design: .monospaced))
                    .focused($focusedField, equals: .pairAddress)
                    .onSubmit {
                        submitPair()
                    }
            }
            
            VStack(alignment: .leading, spacing: 3) {
                Text("wireless_pair_code_label")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                
                TextField("wireless_pair_code_placeholder", text: $pairCode)
                    .textFieldStyle(.roundedBorder)
                    .controlSize(.small)
                    .font(.system(size: 12, design: .monospaced))
                    .onSubmit {
                        submitPair()
                    }
            }
            
            Button(action: submitPair) {
                Label("btn_pair_device", systemImage: "link")
                    .font(.system(size: 12, weight: .medium))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.regular)
            .disabled(!canSubmitPair)
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 12)
    }
    
    private func submitConnect() {
        guard canSubmitConnect else { return }
        statusMessage = nil
        monitor.connectWireless(address: resolvedConnectAddress) { success, message in
            withAnimation(.easeInOut(duration: 0.15)) {
                statusIsError = !success
                statusMessage = message
            }
            if success {
                onBack()
            }
        }
    }
    
    private func submitPair() {
        guard canSubmitPair else { return }
        statusMessage = nil
        let enteredHost = pairAddress.split(separator: ":").first.map(String.init) ?? ""
        monitor.pairWireless(address: pairAddress, code: pairCode) { success, message in
            withAnimation(.easeInOut(duration: 0.15)) {
                statusIsError = !success
                statusMessage = message
                if success {
                    pairCode = ""
                    if !enteredHost.isEmpty {
                        connectHost = enteredHost
                        connectPort = ""
                    }
                    mode = .connect
                }
            }
        }
    }
}

private struct RecentWirelessRow: View {
    let endpoint: WirelessEndpoint
    let isDisabled: Bool
    let onConnect: () -> Void
    let onRemove: () -> Void
    
    @State private var isHovering = false
    
    var body: some View {
        HStack(spacing: 6) {
            Button(action: onConnect) {
                HStack(spacing: 8) {
                    Image(systemName: "wifi")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 16, alignment: .center)
                    
                    VStack(alignment: .leading, spacing: 1) {
                        Text(endpoint.name ?? endpoint.address)
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        
                        if endpoint.name != nil {
                            Text(endpoint.address)
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    
                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(isDisabled)
            
            if isHovering {
                CircularIconButton(
                    systemImage: "xmark",
                    size: 20,
                    iconSize: 9.5,
                    tint: .secondary,
                    action: onRemove
                )
                .help(Text("help_remove_recent"))
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(isHovering && !isDisabled ? Color.primary.opacity(0.08) : Color.clear)
        )
        .padding(.horizontal, 6)
        .onHover { hovering in
            isHovering = hovering
        }
    }
}
