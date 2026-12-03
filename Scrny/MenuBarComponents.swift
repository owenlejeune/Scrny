import SwiftUI

/// Hairline inset divider matching macOS Control Center and Menu Bar popovers.
struct PopoverDivider: View {
    var body: some View {
        Divider()
            .padding(.horizontal, 12)
    }
}

/// Native macOS menu-item-style row with rounded hover pill and optional right-aligned shortcut hint.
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
                    Text(shortcutHint)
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

/// Compact circular borderless icon button for popover headers and row trailing controls.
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
