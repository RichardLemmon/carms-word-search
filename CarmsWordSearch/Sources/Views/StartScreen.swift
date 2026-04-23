import SwiftUI

struct StartScreen: View {
    @ObservedObject var settings: AppSettings
    let subjects: [Subject]
    let onPick: (Subject) -> Void

    private let columns: [GridItem] = [GridItem(.adaptive(minimum: 220, maximum: 260), spacing: 20)]

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Text(Greeting.forDate(Date(), name: settings.momsName))
                    .font(.system(size: 44, weight: .bold))
                    .padding(.top, 36)
                Text("Pick a puzzle:")
                    .font(.title2)
                    .foregroundStyle(.secondary)
                LazyVGrid(columns: columns, spacing: 20) {
                    ForEach(subjects) { subject in
                        SubjectTile(subject: subject) { onPick(subject) }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .background(Color(red: 0.95, green: 0.93, blue: 0.88).ignoresSafeArea())
    }
}
