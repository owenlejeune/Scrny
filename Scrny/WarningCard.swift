import SwiftUI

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

extension Color {
    static let amber = Color(red: 217/255, green: 119/255, blue: 6/255)
}
