import SwiftUI

struct FamilySettingsSheet: View {
    @ObservedObject var settings: AppSettings
    @Binding var customSubjects: [Subject]
    let onDismiss: () -> Void

    @State private var editingSubject: Subject?

    var body: some View {
        NavigationStack {
            Form {
                Section("Mom's name") {
                    TextField("e.g., Carm", text: $settings.momsName)
                    Text("Drives the greeting: \(Greeting.forDate(Date(), name: settings.momsName.isEmpty ? "Carm" : settings.momsName))")
                        .font(.caption).foregroundStyle(.secondary)
                }

                Section("Input") {
                    Picker("Input mode", selection: Binding(
                        get: { settings.inputMode },
                        set: { settings.inputMode = $0 }
                    )) {
                        ForEach(InputMode.allCases) { m in
                            Text(m.label).tag(m)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Section("Difficulty") {
                    Picker("Directions", selection: Binding(
                        get: { settings.directionSet },
                        set: { settings.directionSet = $0 }
                    )) {
                        ForEach(DirectionSet.allCases, id: \.self) { d in
                            Text(d.label).tag(d)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Section("Grid Size") {
                    Picker("Grid size", selection: Binding(
                        get: { settings.gridSize },
                        set: { settings.gridSize = $0 }
                    )) {
                        ForEach(GridSize.allCases) { s in
                            Text(s.label).tag(s)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                    Text("Takes effect on the next puzzle.")
                        .font(.caption).foregroundStyle(.secondary)
                }

                Section("Custom Subjects") {
                    ForEach(customSubjects) { subject in
                        Button {
                            editingSubject = subject
                        } label: {
                            HStack {
                                Text("❤ \(subject.name)")
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    Button {
                        let new = Subject(id: UUID().uuidString, name: "New Subject", words: [], isCustom: true)
                        customSubjects.append(new)
                        editingSubject = new
                    } label: {
                        Label("Add Subject", systemImage: "plus.circle.fill")
                    }
                }
            }
            .navigationTitle("Family Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: onDismiss)
                }
            }
            .sheet(item: $editingSubject) { subject in
                NavigationStack {
                    CustomSubjectEditor(
                        subject: subject,
                        onSave: { updated in
                            if let index = customSubjects.firstIndex(where: { $0.id == subject.id }) {
                                customSubjects[index] = updated
                            }
                            editingSubject = nil
                        },
                        onDelete: {
                            customSubjects.removeAll(where: { $0.id == subject.id })
                            editingSubject = nil
                        }
                    )
                    .navigationTitle("Edit Subject")
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { editingSubject = nil }
                        }
                    }
                }
            }
        }
    }
}
