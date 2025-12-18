//
//  StorageBoxConfigurationView_macOS.swift
//  files
//
//  Created by Schötex IT-Solutions GmbH on 18.12.25.
//

import SwiftUI
import SwiftData

#if os(macOS)
struct StorageBoxConfigurationView_macOS: View {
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
    @State private var isShowingForm = false

    var body: some View {
        NavigationSplitView {
            List {
                Section(header: Text("Configured Storage Boxes")) {
                    if credentials.isEmpty {
                        emptyStateView
                    } else {
                        ForEach(credentials) { credential in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(credential.server)
                                    .font(.headline)
                                HStack(spacing: 12) {
                                    Label(credential.username, systemImage: "person")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                    Label(credential.sambaShare, systemImage: "folder")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                    Label("\(credential.sshPort)", systemImage: "network")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(.vertical, 8)
                            .padding(.horizontal, 4)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedCredential = credential
                                isShowingForm = false
                            }
                            .contextMenu {
                                Button(action: { deleteCredential(credential) }) {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 320, ideal: 360)
            .toolbar {
                ToolbarItem {
                    Button(action: {
                        selectedCredential = nil
                        isShowingForm = true
                        resetForm()
                    }) {
                        Label("Add Storage Box", systemImage: "plus")
                    }
                }
            }
            .navigationTitle("Storage Box Config")
        } detail: {
            if isShowingForm {
                addCredentialCustomView()
            } else if let selectedCredential = selectedCredential {
                credentialDetailView(credential: selectedCredential)
            } else if !credentials.isEmpty {
                Text("Select a storage box to view details")
                    .foregroundColor(.secondary)
                    .font(.title2)
            } else {
                emptyStateDetailView
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "externaldrive.connected.to.line.below")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text("No Storage Boxes Configured")
                .font(.headline)
                .foregroundColor(.secondary)
            Text("Add your first Hetzner Storage Box to get started")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Button(action: {
                selectedCredential = nil
                isShowingForm = true
                resetForm()
            }) {
                Label("Add Storage Box", systemImage: "plus")
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyStateDetailView: some View {
        VStack(spacing: 24) {
            Image(systemName: "externaldrive.badge.questionmark")
                .font(.system(size: 64))
                .foregroundColor(.secondary.opacity(0.5))
            VStack(spacing: 8) {
                Text("Welcome to Files")
                    .font(.title)
                    .fontWeight(.bold)
                Text("Configure your Hetzner Storage Boxes to start managing your files")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func addCredentialCustomView() -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Add Storage Box")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    Text("Configure your Hetzner Storage Box credentials")
                        .font(.body)
                        .foregroundColor(.secondary)
                }

                VStack(spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Server Address")
                            .font(.headline)
                        TextField("e.g., u123456.your-storagebox.de", text: $server)
                            .textFieldStyle(.roundedBorder)
                            .frame(maxWidth: 400)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Username")
                            .font(.headline)
                        TextField("Your username", text: $username)
                            .textFieldStyle(.roundedBorder)
                            .frame(maxWidth: 400)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Password")
                            .font(.headline)
                        SecureField("Your password", text: $password)
                            .textFieldStyle(.roundedBorder)
                            .frame(maxWidth: 400)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Samba/CIFS Share")
                            .font(.headline)
                        TextField("e.g., u123456", text: $sambaShare)
                            .textFieldStyle(.roundedBorder)
                            .frame(maxWidth: 400)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("SSH Port")
                            .font(.headline)
                        TextField("22", text: $sshPort)
                            .textFieldStyle(.roundedBorder)
                            .frame(maxWidth: 400)
                    }
                }

                HStack(spacing: 16) {
                    Button(action: {
                        isShowingForm = false
                        resetForm()
                    }) {
                        Text("Cancel")
                            .frame(width: 100)
                    }
                    .keyboardShortcut(.cancelAction)

                    Button(action: saveCredential) {
                        Text("Save Storage Box")
                            .frame(width: 140)
                    }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
                    .disabled(!isFormValid)
                }
                .padding(.top, 16)
            }
            .padding(40)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func credentialDetailView(credential: StorageBoxCredential) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(credential.server)
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    Text("Storage Box Details")
                        .font(.body)
                        .foregroundColor(.secondary)
                }

                VStack(alignment: .leading, spacing: 24) {
                    GroupBox("Connection Information") {
                        VStack(alignment: .leading, spacing: 16) {
                            LabeledContent("Server", value: credential.server)
                            LabeledContent("Username", value: credential.username)
                            LabeledContent("Password", value: String(repeating: "•", count: credential.password.count))
                            LabeledContent("Samba Share", value: credential.sambaShare)
                            LabeledContent("SSH Port", value: String(credential.sshPort))
                        }
                        .padding(.vertical, 8)
                    }

                    VStack(spacing: 16) {
                        Button(action: {
                            onConnect?(credential)
                        }) {
                            Label("Connect via SMB/CIFS", systemImage: "externaldrive.connected.to.line.below")
                                .frame(maxWidth: .infinity)
                                .padding()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)

                        HStack(spacing: 16) {
                        Button(action: {
                            selectedCredential = nil
                            isShowingForm = true
                            server = credential.server
                            username = credential.username
                            password = credential.password
                            sambaShare = credential.sambaShare
                            sshPort = String(credential.sshPort)
                        }) {
                                Label("Edit", systemImage: "pencil")
                            }

                            Button(role: .destructive, action: { deleteCredential(credential) }) {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            }
            .padding(40)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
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
        isShowingForm = false
        selectedCredential = credential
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
