//
//  FileBrowserView.swift
//  files
//
//  Created by Schötex IT-Solutions GmbH on 18.12.25.
//

import SwiftUI

struct FileBrowserView: View {
    @StateObject private var smbService = SMBService()
    let credential: StorageBoxCredential

    @State private var showingUploadSheet = false
    @State private var showingCreateFolder = false
    @State private var showingCreateFile = false
    @State private var newFolderName = ""
    @State private var newFileName = ""
    @State private var selectedFileURL: URL?

    var body: some View {
#if os(macOS)
        macOSFileBrowser
#elseif os(iOS)
        iOSFileBrowser
#endif
    }

    // MARK: - macOS Implementation
    private var macOSFileBrowser: some View {
        NavigationSplitView {
            fileListSidebar
                .navigationSplitViewColumnWidth(min: 250, ideal: 300)
        } detail: {
            fileGridDetail
        }
        .navigationTitle("\(credential.server) - \(smbService.currentPath)")
        .toolbar {
            ToolbarItemGroup {
                Button(action: { showingCreateFile = true }) {
                    Label("New File", systemImage: "doc.badge.plus")
                }
                Button(action: { showingCreateFolder = true }) {
                    Label("New Folder", systemImage: "folder.badge.plus")
                }
                Button(action: { selectFileForUpload() }) {
                    Label("Upload", systemImage: "square.and.arrow.up")
                }
                Button(action: {
                    Task { await smbService.loadFiles() }
                }) {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                Button(action: {
                    Task { await smbService.testConnection() }
                }) {
                    Label("Test Connection", systemImage: "network")
                }
                Button(action: {
                    Task { await smbService.testConnection() }
                }) {
                    Label("Test Connection", systemImage: "network")
                }
                Button(action: { Task { await smbService.navigateToParent() } }) {
                    Label("Up", systemImage: "arrow.up")
                }
                .disabled(smbService.currentPath == "/")
            }
        }
        .sheet(isPresented: $showingCreateFile) {
            createFileSheet
        }
        .sheet(isPresented: $showingCreateFolder) {
            createFolderSheet
        }
        .sheet(isPresented: $showingUploadSheet) {
            uploadSheet
        }
        .task {
            await smbService.connect(to: credential)
        }
        .onDisappear {
            Task {
                await smbService.disconnect()
            }
        }
    }

    // MARK: - iOS Implementation
    private var iOSFileBrowser: some View {
        NavigationStack {
            fileListView
                .navigationTitle(credential.server)
#if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
#endif
                .toolbar {
#if os(iOS) && !targetEnvironment(macCatalyst)
                    ToolbarItemGroup(placement: .navigationBarTrailing) {
                        Button(action: { showingCreateFile = true }) {
                            Image(systemName: "doc.badge.plus")
                        }
                        Button(action: { showingCreateFolder = true }) {
                            Image(systemName: "folder.badge.plus")
                        }
                        Button(action: { selectFileForUpload() }) {
                            Image(systemName: "square.and.arrow.up")
                        }
                        Button(action: {
                            Task { await smbService.loadFiles() }
                        }) {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
#endif
                }
                .sheet(isPresented: $showingCreateFolder) {
                    createFolderSheet
                }
                .sheet(isPresented: $showingUploadSheet) {
                    uploadSheet
                }
        }
        .task {
            await smbService.connect(to: credential)
        }
        .onDisappear {
            Task {
                await smbService.disconnect()
            }
        }
    }

    // MARK: - Shared Components

    private var fileListSidebar: some View {
        List {
            Section(header: Text("Files")) {
                ForEach(smbService.currentFiles) { file in
                    HStack {
                        Image(systemName: file.iconName)
                            .foregroundColor(file.isDirectory ? .blue : .secondary)
                            .frame(width: 20)

                        VStack(alignment: .leading) {
                            Text(file.name)
                                .font(.system(.body, design: .default))

                            HStack {
                                Text(file.formattedSize)
                                    .font(.caption)
                                    .foregroundColor(.secondary)

                                if let permissions = file.permissions {
                                    Text(permissions)
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }

                        Spacer()

                        Text(file.modifiedDate, style: .date)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if file.isDirectory {
                            Task { await smbService.navigateToDirectory(file) }
                        }
                    }
                    .contextMenu {
                        Button(action: {
#if os(macOS)
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(file.name, forType: .string)
#else
                            UIPasteboard.general.string = file.name
#endif
                        }) {
                            Label("Copy Name", systemImage: "doc.on.doc")
                        }

                        if !file.isDirectory {
                            Button(action: {
                                Task {
                                    do {
                                        try await smbService.downloadFile(file)
                                        print("File downloaded successfully: \(file.name)")
                                    } catch {
                                        print("Download failed: \(error)")
                                    }
                                }
                            }) {
                                Label("Download", systemImage: "square.and.arrow.down")
                            }
                        }

                        Button(action: {
                            // Get info functionality could be added here
                            print("Get info for: \(file.name)")
                        }) {
                            Label("Get Info", systemImage: "info.circle")
                        }

                        Button(role: .destructive, action: {
                            Task {
                                do {
                                    try await smbService.deleteFile(file)
                                    print("File deleted successfully: \(file.name)")
                                } catch {
                                    print("Delete failed: \(error)")
                                }
                            }
                        }) {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }
        }
    }

    private var fileListView: some View {
        List {
            Section(header: Text("Files in \(smbService.currentPath)")) {
                ForEach(smbService.currentFiles) { file in
                    if file.isDirectory {
                        NavigationLink(destination: {
                            FileBrowserView(credential: credential)
                                .onAppear {
                                    // This would need to be handled differently in a real implementation
                                    // For now, just navigate to directory
                                    Task {
                                        await smbService.navigateToDirectory(file)
                                    }
                                }
                        }) {
                            fileRow(for: file)
                        }
                    } else {
                        fileRow(for: file)
                        .swipeActions(edge: .trailing) {
                            Button(action: {
                                Task {
                                    do {
                                        try await smbService.downloadFile(file)
                                        print("File downloaded successfully: \(file.name)")
                                    } catch {
                                        print("Download failed: \(error)")
                                    }
                                }
                            }) {
                                Label("Download", systemImage: "square.and.arrow.down")
                            }
                            .tint(.blue)

                            Button(role: .destructive, action: {
                                Task {
                                    do {
                                        try await smbService.deleteFile(file)
                                        print("File deleted successfully: \(file.name)")
                                    } catch {
                                        print("Delete failed: \(error)")
                                    }
                                }
                            }) {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                        .swipeActions(edge: .leading) {
                            Button(action: {
                                // Copy name to clipboard
                                UIPasteboard.general.string = file.name
                                print("Copied to clipboard: \(file.name)")
                            }) {
                                Label("Copy", systemImage: "doc.on.doc")
                            }
                            .tint(.green)
                        }
                    }
                }
            }
        }
#if os(iOS)
        .listStyle(.insetGrouped)
#endif
    }

    private var fileGridDetail: some View {
        ScrollView {
            LazyVGrid(columns: [
                GridItem(.adaptive(minimum: 120, maximum: 150), spacing: 16)
            ], spacing: 16) {
                ForEach(smbService.currentFiles) { file in
                    VStack {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.secondary.opacity(0.1))
                                .frame(width: 80, height: 80)

                            Image(systemName: file.iconName)
                                .font(.system(size: 32))
                                .foregroundColor(file.isDirectory ? .blue : .secondary)
                        }

                        Text(file.name)
                            .font(.caption)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                            .frame(height: 32)

                        if !file.isDirectory {
                            Text(file.formattedSize)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(8)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if file.isDirectory {
                            Task { await smbService.navigateToDirectory(file) }
                        }
                    }
                    .contextMenu {
                        Button(action: {
#if os(macOS)
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(file.name, forType: .string)
#else
                            UIPasteboard.general.string = file.name
#endif
                        }) {
                            Label("Copy Name", systemImage: "doc.on.doc")
                        }

                        if !file.isDirectory {
                            Button(action: {
                                Task {
                                    do {
                                        try await smbService.downloadFile(file)
                                        print("File downloaded successfully: \(file.name)")
                                    } catch {
                                        print("Download failed: \(error)")
                                    }
                                }
                            }) {
                                Label("Download", systemImage: "square.and.arrow.down")
                            }
                        }

                        Button(action: {
                            // Get info functionality could be added here
                            print("Get info for: \(file.name)")
                        }) {
                            Label("Get Info", systemImage: "info.circle")
                        }

                        Button(role: .destructive, action: {
                            Task {
                                do {
                                    try await smbService.deleteFile(file)
                                    print("File deleted successfully: \(file.name)")
                                } catch {
                                    print("Delete failed: \(error)")
                                }
                            }
                        }) {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }
            .padding(20)
        }
    }

    private func fileRow(for file: SMBFile) -> some View {
        HStack {
            Image(systemName: file.iconName)
                .foregroundColor(file.isDirectory ? .blue : .secondary)
                .frame(width: 24)

            VStack(alignment: .leading) {
                Text(file.name)
                    .font(.body)

                HStack {
                    Text(file.formattedSize)
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Spacer()

                    Text(file.modifiedDate, style: .date)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var createFileSheet: some View {
        VStack(spacing: 20) {
            Text("Create New File")
                .font(.headline)

            TextField("File name", text: $newFileName)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal)

            HStack {
                Button("Cancel") {
                    newFileName = ""
                    showingCreateFile = false
                }

                Button("Create") {
                    Task {
                        do {
                            try await smbService.createFile(name: newFileName)
                            newFileName = ""
                            showingCreateFile = false
                        } catch {
                            print("Error creating file: \(error.localizedDescription)")
                            // TODO: Show error alert to user
                        }
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(newFileName.isEmpty)
            }
        }
        .padding()
        .frame(width: 300, height: 150)
    }

    private var createFolderSheet: some View {
        VStack(spacing: 20) {
            Text("Create New Folder")
                .font(.headline)

            TextField("Folder name", text: $newFolderName)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal)

            HStack {
                Button("Cancel") {
                    newFolderName = ""
                    showingCreateFolder = false
                }

                Button("Create") {
                    Task {
                        try await smbService.createDirectory(name: newFolderName)
                        newFolderName = ""
                        showingCreateFolder = false
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(newFolderName.isEmpty)
            }
        }
        .padding()
        .frame(width: 300, height: 150)
    }

    private var uploadSheet: some View {
        VStack(spacing: 20) {
            Text("Upload File")
                .font(.headline)

            Text("Select a file to upload to the current directory")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button("Select File") {
                showingUploadSheet = false
                selectFileForUpload()
            }
            .buttonStyle(.borderedProminent)

            Button("Cancel") {
                showingUploadSheet = false
            }
        }
        .padding()
        .frame(width: 300, height: 150)
    }

    private func selectFileForUpload() {
        #if os(macOS)
        let openPanel = NSOpenPanel()
        openPanel.canChooseFiles = true
        openPanel.canChooseDirectories = false
        openPanel.allowsMultipleSelection = false

        if openPanel.runModal() == .OK, let url = openPanel.url {
            uploadFile(at: url)
        }
        #else
        // For iOS, we'll use a simple file selection
        // This would need UIDocumentPickerViewController in a real implementation
        print("File selection for iOS not yet implemented")
        #endif
    }

    private func uploadFile(at url: URL) {
        Task {
            do {
                let fileName = url.lastPathComponent
                let fileData = try Data(contentsOf: url)
                try await smbService.uploadFile(name: fileName, data: fileData)
                print("File uploaded successfully: \(fileName)")
            } catch {
                print("Upload failed: \(error)")
            }
        }
    }
}

#Preview {
    FileBrowserView(credential: StorageBoxCredential(
        server: "u123456.your-storagebox.de",
        username: "u123456",
        sambaShare: "u123456",
        sshPort: 22
    ))
}
