import SwiftUI
import CourtsideEngine

public struct CourtsideRootView: View {
    public init() {}

    public var body: some View {
        ContentUnavailableView(
            "Courtside",
            systemImage: "basketball",
            description: Text("Live game card lands in M2.")
        )
    }
}

#Preview {
    CourtsideRootView()
}
