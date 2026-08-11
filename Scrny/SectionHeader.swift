import SwiftUI

struct SectionHeader: View {
    let title: String
    var body: some View {
        Text(title)
            .font(.subheadline)
            .fontWeight(.bold)
            .foregroundColor(.secondary)
            .padding(.leading, 4)
            .padding(.top, 6)
    }
}
