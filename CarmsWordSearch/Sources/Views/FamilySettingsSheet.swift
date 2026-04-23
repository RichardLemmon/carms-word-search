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
                                    .foregroundStyle(.primary)
                                Text("(\(subject.words.count))")
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .onDelete { indexSet in
                        customSubjects.remove(atOffsets: indexSet)
                    }
                    Button {
                        // Create a blank draft — NOT yet appended to customSubjects.
                        // onSave will append it if the caregiver commits.
                        editingSubject = Subject(id: UUID().uuidString, name: "", words: [], isCustom: true)
                    } label: {
                        Label("Create Game Subject", systemImage: "plus.circle.fill")
                    }

                    if customSubjects.isEmpty {
                        Text("No custom subjects yet. Tap “Create Game Subject” to add one — names of family, pets, places, favorite foods, anything meaningful.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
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
                let isExisting = customSubjects.contains(where: { $0.id == subject.id })
                NavigationStack {
                    CustomSubjectEditor(
                        subject: subject,
                        onSave: { updated in
                            if let index = customSubjects.firstIndex(where: { $0.id == updated.id }) {
                                customSubjects[index] = updated
                            } else {
                                customSubjects.append(updated)
                            }
                            editingSubject = nil
                        },
                        onDelete: isExisting ? {
                            customSubjects.removeAll(where: { $0.id == subject.id })
                            editingSubject = nil
                        } : nil
                    )
                    .navigationTitle(isExisting ? "Edit Subject" : "New Game Subject")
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
