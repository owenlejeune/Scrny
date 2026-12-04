import SwiftUI

struct PopoverDivider: View {
    var body: some View {
        Divider()
            .padding(.horizontal, 12)
    }
}

struct MenuActionRow: View {
    let title: LocalizedStringKey
    var systemImage: String? = nil
    var shortcutHint: String? = nil
    var role: ButtonRole? = nil
    var isDisabled: Bool = false
    let action: () -> Void
    
    @State private var isHovering = false
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(foregroundColor)
                        .frame(width: 16, alignment: .center)
                }
                
                Text(title)
                    .font(.system(size: 13))
                    .foregroundStyle(foregroundColor)
                    .lineLimit(1)
                
                Spacer(minLength: 8)
                
                if let shortcutHint {
                    Text(verbatim: shortcutHint)
                        .font(.system(size: 12))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(isHovering && !isDisabled ? Color.primary.opacity(0.08) : Color.clear)
            )
            .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .padding(.horizontal, 6)
        .onHover { hovering in
            isHovering = hovering
        }
    }
    
    private var foregroundColor: Color {
        if isDisabled {
            return Color.secondary.opacity(0.5)
        }
        if role == .destructive {
            return .red
        }
        return .primary
    }
}

struct CircularIconButton: View {
    let systemImage: String
    var size: CGFloat = 24
    var iconSize: CGFloat = 11.5
    var tint: Color = .secondary
    var isHighlighted: Bool = false
    var isDisabled: Bool = false
    let action: () -> Void
    
    @State private var isHovering = false
    
    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: iconSize, weight: .semibold))
                .foregroundStyle(iconColor)
                .frame(width: size, height: size)
                .background(
                    Circle()
                        .fill(backgroundFill)
                )
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.12)) {
                isHovering = hovering
            }
        }
    }
    
    private var iconColor: Color {
        if isDisabled {
            return .secondary.opacity(0.4)
        }
        if isHighlighted {
            return .accentColor
        }
        return isHovering ? .primary : tint
    }
    
    private var backgroundFill: Color {
        if isHovering && !isDisabled {
            return Color.primary.opacity(0.1)
        }
        if isHighlighted {
            return Color.accentColor.opacity(0.12)
        }
        return Color.clear
    }
}

struct ActionBannerView: View {
    let banner: ActionBanner
    let onReveal: (URL) -> Void
    let onDismiss: () -> Void
    
    @State private var isHoveringAction = false
    @State private var didCopyLog = false
    
    private var tintColor: Color {
        if banner.isError { return .orange }
        return banner.revealURL != nil ? .accentColor : .green
    }
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: banner.icon)
                .font(.system(size: 13))
                .foregroundStyle(tintColor)
                .frame(width: 22, height: 22)
            
            VStack(alignment: .leading, spacing: 1) {
                Text(banner.title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                
                if let subtitle = banner.subtitle {
                    Text(subtitle)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                        .truncationMode(.tail)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            
            Spacer(minLength: 4)
            
            if let url = banner.revealURL {
                Button(action: { onReveal(url) }) {
                    Text("btn_reveal_in_finder")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(Color.primary.opacity(isHoveringAction ? 0.14 : 0.08))
                        )
                }
                .buttonStyle(.plain)
                .onHover { hovering in
                    isHoveringAction = hovering
                }
            } else if let logText = banner.copyLogText {
                Button(action: {
                    ClipboardService.copyString(logText)
                    withAnimation(.easeInOut(duration: 0.12)) {
                        didCopyLog = true
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            didCopyLog = false
                        }
                    }
                }) {
                    HStack(spacing: 3) {
                        if didCopyLog {
                            Image(systemName: "checkmark")
                                .font(.system(size: 9.5, weight: .semibold))
                        }
                        Text(didCopyLog ? LocalizedStringKey("btn_copied") : LocalizedStringKey("btn_copy_log"))
                    }
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(
                        Capsule()
                            .fill(Color.primary.opacity(isHoveringAction ? 0.14 : 0.08))
                    )
                }
                .buttonStyle(.plain)
                .onHover { hovering in
                    isHoveringAction = hovering
                }
                .help(Text("help_copy_log"))
            }
            
            CircularIconButton(
                systemImage: "xmark",
                size: 20,
                iconSize: 9.5,
                tint: .secondary,
                action: onDismiss
            )
            .help(Text("btn_dismiss"))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(tintColor.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(tintColor.opacity(0.2), lineWidth: 0.5)
        )
    }
}

struct OptionToggleRow: View {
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

struct SubOptionToggleRow: View {
    let title: LocalizedStringKey
    let helpKey: LocalizedStringKey
    @Binding var isOn: Bool
    
    var body: some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            
            Spacer(minLength: 8)
            
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
        }
        .help(Text(helpKey))
    }
}

struct OptionPickerRow<SelectionValue: Hashable, Content: View>: View {
    let title: LocalizedStringKey
    let systemImage: String
    let helpKey: LocalizedStringKey
    @Binding var selection: SelectionValue
    @ViewBuilder let content: () -> Content
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 16, alignment: .center)
            
            Text(title)
                .font(.system(size: 12.5))
                .foregroundStyle(.primary)
                .lineLimit(1)
            
            Spacer(minLength: 8)
            
            Picker("", selection: $selection) {
                content()
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .controlSize(.small)
            .fixedSize()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 4)
        .help(Text(helpKey))
    }
}
