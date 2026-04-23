import SwiftUI

struct CustomSubjectEditor: View {
    let originalID: String
    let onSave: (Subject) -> Void
    let onDelete: (() -> Void)?

    @State private var name: String
    @State private var wordsText: String

    init(subject: Subject, onSave: @escaping (Subject) -> Void, onDelete: (() -> Void)? = nil) {
        self.originalID = subject.id
        self.onSave = onSave
        self.onDelete = onDelete
        self._name = State(initialValue: subject.name)
        self._wordsText = State(initialValue: subject.words.joined(separator: "\n"))
    }

    var body: some View {
        Form {
            Section("Name") {
                TextField("e.g., Grandkids", text: $name)
            }
            Section("Words (one per line)") {
                TextEditor(text: $wordsText)
                    .frame(minHeight: 200)
                    .font(.system(.body, design: .monospaced))
                    .autocorrectionDisabled(true)
                    .textInputAutocapitalization(.characters)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Letters only, 2–10 letters each. Spaces and accents are stripped. Need at least 6 words.")
                    Text("• 6+ works on the Small grid (8×8)")
                    Text("• 9+ works on Medium (12×12)")
                    Text("• 12+ works on Full (16×16)")
                }
                .font(.caption).foregroundStyle(.secondary)
            }
            if !validationIssues.isEmpty {
                Section {
                    ForEach(validationIssues, id: \.self) { issue in
                        Label(issue, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                    }
                }
            }
            Section {
                Button("Save") {
                    let saved = Subject(
                        id: originalID,
                        name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                        words: sanitizedWords,
                        isCustom: true
                    )
                    onSave(saved)
                }
                .disabled(!validationIssues.isEmpty)

                if let onDelete = onDelete {
                    Button("Delete subject", role: .destructive, action: onDelete)
                }
            }
        }
    }

    /// Uppercase, letters-only, stripped of whitespace / accents / apostrophes so real names
    /// (e.g. "O'Brien", "José", "Mary Ann") round-trip to grid-safe "OBRIEN" / "JOSE" /
    /// "MARYANN".
    private var sanitizedWords: [String] {
        wordsText
            .split(whereSeparator: \.isNewline)
            .map { line -> String in
                let folded = line.folding(options: .diacriticInsensitive, locale: .current)
                let letters = folded.unicodeScalars.filter { CharacterSet.letters.contains($0) }
                return String(String.UnicodeScalarView(letters)).uppercased()
            }
            .filter { !$0.isEmpty }
    }

    private var validationIssues: [String] {
        var issues: [String] = []
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            issues.append("Subject name is required.")
        }
        let words = sanitizedWords
        if words.count < 6 {
            issues.append("Need at least 6 words (have \(words.count)).")
        }
        for w in words {
            if !(2...10).contains(w.count) {
                issues.append("\"\(w)\" must be 2–10 letters.")
            } else if !w.allSatisfy({ $0.isLetter && $0.isASCII }) {
                issues.append("\"\(w)\" contains non-letters.")
            }
        }
        return issues
    }
}
