import SwiftUI
import AppKit

struct WarningCard: View {
    let title: LocalizedStringKey
    var subtitle: LocalizedStringKey? = nil
    var actionUrl: String? = nil
    var actionText: LocalizedStringKey? = nil
    
    @State private var isHoveringLink = false
    
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.orange)
                .font(.system(size: 15))
                .frame(width: 24, height: 24)
            
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.primary)
                
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            
            Spacer(minLength: 4)
            
            if let actionUrl, let actionText, let url = URL(string: actionUrl) {
                Button(action: {
                    NSWorkspace.shared.open(url)
                }) {
                    HStack(spacing: 2) {
                        Text(actionText)
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 9, weight: .semibold))
                    }
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(
                        Capsule()
                            .fill(Color.primary.opacity(isHoveringLink ? 0.12 : 0.06))
                    )
                }
                .buttonStyle(.plain)
                .onHover { hovering in
                    isHoveringLink = hovering
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.orange.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color.orange.opacity(0.18), lineWidth: 0.5)
        )
    }
}
