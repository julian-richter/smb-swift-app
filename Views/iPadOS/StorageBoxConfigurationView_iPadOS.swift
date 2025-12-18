//
//  StorageBoxConfigurationView_iPadOS.swift
//  files
//
//  Created by Schötex IT-Solutions GmbH on 18.12.25.
//

import SwiftUI
import SwiftData

#if targetEnvironment(macCatalyst)
struct StorageBoxConfigurationView_iPadOS: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var credentials: [StorageBoxCredential]

    var onConnect: ((StorageBoxCredential) -> Void)?

    @State private var server = ""
    @State private var username = ""
    @State private var password = ""
    @State private var sambaShare = ""
    @State private var sshPort = "22"

    @State private var showingAddForm = false
    @State private var selectedCredential: StorageBoxCredential?

    var body: some View {
        NavigationSplitView {
            List {
                Section(header: Text("Configured Storage Boxes")) {
                    ForEach(credentials) { credential in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(credential.server)
                                .font(.headline)
                            Text("User: \(credential.username)")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Text("Share: \(credential.sambaShare)")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Text("SSH Port: \(credential.sshPort)")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 4)
                        .swipeActions {
                            Button(role: .destructive) {
                                deleteCredential(credential)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                        .onTapGesture {
                            selectedCredential = credential
                        }
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 250, ideal: 300)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    EditButton()
                }
                ToolbarItem {
                    Button(action: { showingAddForm = true }) {
                        Label("Add Storage Box", systemImage: "plus")
                    }
                }
            }
            .navigationTitle("Storage Box Config")
        } detail: {
            if let selectedCredential = selectedCredential {
                credentialDetailView(credential: selectedCredential)
            } else {
                Text("Select a storage box to view details")
                    .foregroundColor(.secondary)
            }
        }
        .sheet(isPresented: $showingAddForm) {
            addCredentialForm()
        }
    }

    private func addCredentialForm() -> some View {
        NavigationStack {
            Form {
                Section(header: Text("Storage Box Details")) {
                    TextField("Server", text: $server)
                    TextField("Username", text: $username)
                    SecureField("Password", text: $password)
                    TextField("Samba/CIFS Share", text: $sambaShare)
                    TextField("SSH Port", text: $sshPort)
                }
            }
            .navigationTitle("Add Storage Box")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        resetForm()
                        showingAddForm = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveCredential()
                    }
                    .disabled(!isFormValid)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func credentialDetailView(credential: StorageBoxCredential) -> some View {
        Form {
            Section(header: Text("Connection Details")) {
                LabeledContent("Server", value: credential.server)
                LabeledContent("Username", value: credential.username)
                LabeledContent("Password", value: String(repeating: "•", count: credential.password.count))
                LabeledContent("Samba Share", value: credential.sambaShare)
                LabeledContent("SSH Port", value: String(credential.sshPort))
            }

            Section {
                Button(action: {
                    onConnect?(credential)
                }) {
                    Label("Connect via SMB/CIFS", systemImage: "externaldrive.connected.to.line.below")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
        }
        .navigationTitle("Storage Box Details")
    }

    private func saveCredential() {
        guard let port = Int(sshPort), port > 0 && port <= 65535 else { return }

        let credential = StorageBoxCredential(
            server: server,
            username: username,
            password: password,
            sambaShare: sambaShare,
            sshPort: port
        )

        modelContext.insert(credential)
        resetForm()
        showingAddForm = false
    }

    private func deleteCredential(_ credential: StorageBoxCredential) {
        modelContext.delete(credential)
    }

    private func resetForm() {
        server = ""
        username = ""
        password = ""
        sambaShare = ""
        sshPort = "22"
    }

    private var isFormValid: Bool {
        !server.isEmpty &&
        !username.isEmpty &&
        !password.isEmpty &&
        !sambaShare.isEmpty &&
        Int(sshPort) != nil &&
        (Int(sshPort) ?? 0) > 0 &&
        (Int(sshPort) ?? 0) <= 65535
    }
}
#endif
