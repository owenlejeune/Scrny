import SwiftUI

struct AppPickerView: View {
    @ObservedObject var monitor: DeviceMonitor
    let device: Device
    @Binding var selectedPackage: String
    @Binding var selectedName: String
    let onBack: () -> Void
    
    @State private var searchText = ""
    @State private var showSystemApps = false
    @FocusState private var isSearchFocused: Bool
    
    private var allApps: [InstalledApp] {
        monitor.installedAppsByDevice[device.id] ?? []
    }
    
    private var isLoading: Bool {
        monitor.loadingAppsForDevice.contains(device.id)
    }
    
    private var hasUserApps: Bool {
        allApps.contains { !$0.isSystem }
    }
    
    private var hasSystemApps: Bool {
        allApps.contains { $0.isSystem }
    }
    
    private var trimmedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private var filteredApps: [InstalledApp] {
        let query = trimmedSearch
        if !query.isEmpty {
            return allApps.filter {
                $0.name.localizedCaseInsensitiveContains(query) ||
                $0.packageName.localizedCaseInsensitiveContains(query)
            }
        }
        if !showSystemApps && hasUserApps {
            return allApps.filter { !$0.isSystem }
        }
        return allApps
    }
    
    private var customPackageCandidate: String? {
        let query = trimmedSearch
        guard !query.isEmpty,
              query.contains("."),
              !query.contains(" "),
              !allApps.contains(where: { $0.packageName.caseInsensitiveCompare(query) == .orderedSame }) else {
            return nil
        }
        return query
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
                
                VStack(alignment: .leading, spacing: 0) {
                    Text("opt_start_app")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    
                    Text(monitor.displayName(for: device))
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                
                Spacer(minLength: 4)
                
                if isLoading {
                    ProgressView()
                        .controlSize(.mini)
                        .frame(width: 24, height: 24)
                } else {
                    CircularIconButton(
                        systemImage: "arrow.clockwise",
                        size: 24,
                        iconSize: 11,
                        tint: .secondary,
                        action: {
                            monitor.fetchInstalledApps(for: device, force: true)
                        }
                    )
                    .help(Text("help_refresh_apps"))
                }
            }
            .padding(.horizontal, 10)
            .padding(.top, 10)
            .padding(.bottom, 8)
            
            PopoverDivider()
            
            VStack(spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.secondary)
                    
                    TextField("search_apps_placeholder", text: $searchText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12.5))
                        .focused($isSearchFocused)
                        .onSubmit {
                            if let candidate = customPackageCandidate {
                                selectApp(packageName: candidate, name: candidate)
                            } else if let first = filteredApps.first {
                                selectApp(packageName: first.packageName, name: first.name)
                            }
                        }
                    
                    if !searchText.isEmpty {
                        Button(action: {
                            searchText = ""
                        }) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 11.5))
                                .foregroundStyle(.tertiary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Color.primary.opacity(0.06))
                )
                
                if trimmedSearch.isEmpty && hasUserApps && hasSystemApps {
                    Picker("", selection: $showSystemApps) {
                        Text("app_filter_user").tag(false)
                        Text("app_filter_all").tag(true)
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .controlSize(.small)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            
            PopoverDivider()
            
            if isLoading && allApps.isEmpty {
                VStack(spacing: 8) {
                    ProgressView()
                        .controlSize(.small)
                    Text("status_loading_apps")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 220)
            } else if filteredApps.isEmpty && customPackageCandidate == nil {
                VStack(spacing: 6) {
                    Image(systemName: "square.grid.2x2")
                        .font(.system(size: 22, weight: .light))
                        .foregroundStyle(.tertiary)
                    Text(allApps.isEmpty ? LocalizedStringKey("status_no_apps_found") : LocalizedStringKey("status_no_matching_apps"))
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(.secondary)
                    Text("status_custom_package_hint")
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 20)
                .frame(maxWidth: .infinity)
                .frame(height: 220)
            } else {
                ScrollView(.vertical) {
                    LazyVStack(spacing: 1) {
                        if let candidate = customPackageCandidate {
                            AppSelectionRow(
                                title: String(format: NSLocalizedString("btn_use_package", comment: ""), candidate),
                                subtitle: NSLocalizedString("label_custom_package", comment: ""),
                                isSelected: selectedPackage == candidate
                            ) {
                                selectApp(packageName: candidate, name: candidate)
                            }
                        }
                        
                        ForEach(filteredApps) { app in
                            AppSelectionRow(
                                title: app.name,
                                subtitle: app.packageName,
                                isSelected: selectedPackage == app.packageName
                            ) {
                                selectApp(packageName: app.packageName, name: app.name)
                            }
                        }
                    }
                    .padding(.vertical, 6)
                }
                .frame(height: 260)
            }
            
            if !selectedPackage.isEmpty {
                PopoverDivider()
                
                MenuActionRow(
                    title: "btn_clear_app_selection",
                    action: {
                        selectedPackage = ""
                        selectedName = ""
                        onBack()
                    }
                )
                .padding(.vertical, 6)
            }
        }
        .onAppear {
            isSearchFocused = true
            monitor.fetchInstalledApps(for: device)
        }
    }
    
    private func selectApp(packageName: String, name: String) {
        selectedPackage = packageName
        selectedName = name
        onBack()
    }
}

private struct AppSelectionRow: View {
    let title: String
    let subtitle: String
    let isSelected: Bool
    let action: () -> Void
    
    @State private var isHovering = false
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    
                    if subtitle != title {
                        Text(subtitle)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                }
                
                Spacer(minLength: 4)
                
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(isHovering ? Color.primary.opacity(0.08) : Color.clear)
            )
            .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 6)
        .onHover { hovering in
            isHovering = hovering
        }
    }
}
