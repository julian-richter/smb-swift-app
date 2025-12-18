//
//  SMBService.swift
//  files
//
//  Created by Schötex IT-Solutions GmbH on 18.12.25.
//

import Foundation
import Combine
import SMBClient

// MARK: - Data Models

struct SMBFile: Identifiable, Hashable {
    let id: String
    let name: String
    let path: String
    let isDirectory: Bool
    let size: Int64
    let modifiedDate: Date
    let permissions: String?

    var formattedSize: String {
        if isDirectory {
            return "--"
        }
        return ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }

    var fileExtension: String {
        return (name as NSString).pathExtension.lowercased()
    }

    var iconName: String {
        if isDirectory {
            return "folder"
        }

        switch fileExtension {
        case "pdf": return "doc.richtext"
        case "txt", "md": return "doc.text"
        case "jpg", "jpeg", "png", "gif", "bmp": return "photo"
        case "mp4", "mov", "avi", "mkv": return "film"
        case "mp3", "wav", "aac", "flac": return "music.note"
        case "zip", "rar", "7z", "tar", "gz": return "doc.zipper"
        case "app", "exe": return "app.dashed"
        default: return "doc"
        }
    }
}

enum SMBConnectionState: Equatable {
    case disconnected
    case connecting
    case connected
    case error(String)
}

enum SMBError: Error {
    case notConnected
    case invalidPath
    case permissionDenied
    case networkError(String)
}

// MARK: - SMB Service

class SMBService: ObservableObject {
    @Published var connectionState: SMBConnectionState = .disconnected
    @Published var currentFiles: [SMBFile] = []
    @Published var currentPath: String = ""

    private var connectedCredential: StorageBoxCredential?
    private var smbClient: SMBClient?

    // Test connection status
    var isConnected: Bool {
        connectionState == .connected && smbClient != nil
    }

    // MARK: - Connection Management

    func connect(to credential: StorageBoxCredential) async {
        connectionState = .connecting
        connectedCredential = credential

        print("SMBService: === CREDENTIALS BEING USED ===")
        print("SMBService: Server: \(credential.server)")
        print("SMBService: Username: \(credential.username)")
        print("SMBService: Raw Share Input: \(credential.sambaShare)")

        // Extract share name from raw input - remove server part if present
        var shareName = credential.sambaShare
        if shareName.hasPrefix("//") {
            // Handle UNC path format: //server/share -> share
            let components = shareName.split(separator: "/").filter { !$0.isEmpty }
            if components.count >= 2 {
                shareName = String(components[1]) // Take the share part
            }
        } else if shareName.contains("/") {
            // Handle server/share format: server/share -> share
            let components = shareName.split(separator: "/")
            shareName = String(components.last ?? components[0])
        }

        print("SMBService: Extracted Share Name: '\(shareName)'")
        print("SMBService: Password length: \(credential.password.count) characters")
        print("SMBService: ==================================")

        print("SMBService: Connecting to \(credential.server) with user \(credential.username)")

        // Test URL creation to verify entitlements work
        let testURL = URL(string: "smb://\(credential.server)/\(credential.username)")!
        print("SMBService: Test URL creation successful: \(testURL)")

        do {
            // Create SMB client with SMBClient
            smbClient = SMBClient(host: credential.server)
            print("SMBService: SMBClient instance created")

            // Extract share name properly
        var shareName = credential.sambaShare
        if shareName.hasPrefix("//") {
            // Handle UNC path format: //server/share -> share
            let components = shareName.split(separator: "/").filter { !$0.isEmpty }
            if components.count >= 2 {
                shareName = String(components[1]) // Take the share part
            }
        } else if shareName.contains("/") {
            // Handle server/share format: server/share -> share
            let components = shareName.split(separator: "/")
            shareName = String(components.last ?? components[0])
        }

        // CRITICAL: LOGIN FIRST, then connectShare (SMBClient requirement)
        print("SMBService: Attempting login...")
        try await smbClient?.login(username: credential.username, password: credential.password)
        print("SMBService: Login successful")

        print("SMBService: Attempting to connect to share: '\(shareName)'")
        try await smbClient?.connectShare(shareName)
        print("SMBService: Connected to share '\(shareName)'")

            connectionState = .connected
            currentPath = ""

            // Load real files
            await loadFiles()
        } catch {
            print("SMBService: === CONNECTION ANALYSIS ===")
            print("SMBService: CLI works but App doesn't - possible causes:")
            print("SMBService: 1. App Sandbox restrictions (even with disabled sandbox)")
            print("SMBService: 2. SMBClient library limitations in app context")
            print("SMBService: 3. Missing network entitlements")
            print("SMBService: 4. macOS security policies blocking SMB in apps")
            print("SMBService: Error: \(error)")
            print("SMBService: Error code: \((error as NSError).code)")
            print("SMBService: Error domain: \((error as NSError).domain)")
            print("SMBService: ================================")
            connectionState = .error("Failed to connect: \(error.localizedDescription)")
            smbClient = nil
        }
    }

    func disconnect() async {
        do {
            try await smbClient?.disconnectShare()
            try await smbClient?.logoff()
            print("SMBService: Disconnected successfully")
        } catch {
            print("SMBService: Error disconnecting: \(error)")
        }

        smbClient = nil
        connectionState = .disconnected
        connectedCredential = nil
        currentFiles = []
        currentPath = ""
    }

    // MARK: - File Operations

    func loadFiles() async {
        guard connectionState == .connected, let smbClient = smbClient else {
            print("SMBService: Cannot load files - not connected or no client")
            return
        }

        print("SMBService: Loading files from path: \(currentPath)")

        do {
            let files = try await smbClient.listDirectory(path: currentPath)
            print("SMBService: Found \(files.count) files")
            currentFiles = files.map { smbFile in
                SMBFile(
                    id: smbFile.name,
                    name: smbFile.name,
                    path: currentPath.isEmpty ? smbFile.name : "\(currentPath)/\(smbFile.name)",
                    isDirectory: smbFile.isDirectory,
                    size: Int64(smbFile.size),
                    modifiedDate: smbFile.lastWriteTime,
                    permissions: nil
                )
            }.filter { smbFile in
                // Filter out "." and ".." directories
                smbFile.name != "." && smbFile.name != ".."
            }
            print("SMBService: Successfully loaded \(currentFiles.count) files")
        } catch {
            print("SMBService: Error loading files: \(error)")
            connectionState = .error("Failed to load files: \(error.localizedDescription)")
            currentFiles = []
        }
    }

    func navigateToDirectory(_ file: SMBFile) async {
        guard file.isDirectory else { return }

        currentPath = file.path
        await loadFiles()
    }

    func navigateToParent() async {
        guard !currentPath.isEmpty else { return }

        let components = currentPath.split(separator: "/").dropLast()
        currentPath = components.isEmpty ? "" : components.joined(separator: "/")
        await loadFiles()
    }

// MARK: - Helper Methods

    // MARK: - File Actions

    func downloadFile(_ file: SMBFile) async throws {
        guard let smbClient = smbClient else {
            throw SMBError.notConnected
        }

        // Get downloads directory for saving the file
        let downloadsURL = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first!
        let destinationURL = downloadsURL.appendingPathComponent(file.name)

        // Download the file
        let data = try await smbClient.download(path: file.path)
        try data.write(to: destinationURL)
        print("SMBService: File downloaded to \(destinationURL.path)")
    }

    func uploadFile(name: String, data: Data) async throws {
        guard let smbClient = smbClient else {
            throw SMBError.notConnected
        }

        let uploadPath = currentPath.isEmpty ? name : "\(currentPath)/\(name)"

        // Upload the file directly with data
        try await smbClient.upload(content: data, path: uploadPath)

        await loadFiles() // Refresh the file list
    }

    func createDirectory(name: String) async throws {
        guard let smbClient = smbClient else {
            throw SMBError.notConnected
        }

        let directoryPath = currentPath.hasSuffix("/") ? "\(currentPath)\(name)" : "\(currentPath)/\(name)"

        // Create the directory
        try await smbClient.createDirectory(path: directoryPath)

        await loadFiles() // Refresh the file list
    }

    func testConnection() async {
        print("SMBService: Testing connection...")
        print("SMBService: Connection state: \(connectionState)")
        print("SMBService: SMB client exists: \(smbClient != nil)")
        print("SMBService: Current path: \(currentPath)")
        print("SMBService: Current files count: \(currentFiles.count)")

        if connectionState == .connected {
            await loadFiles() // Try to refresh files
        } else {
            // Try a simple connection test
            do {
                let testClient = SMBClient(host: "127.0.0.1") // Localhost test
                print("SMBService: Test client created successfully")
                // This will fail but shows if SMBClient can be instantiated
            } catch {
                print("SMBService: Even test client creation failed: \(error)")
            }
        }
    }

    func createFile(name: String) async throws {
        guard let smbClient = smbClient else {
            print("SMBService: Not connected to SMB server")
            throw SMBError.notConnected
        }

        let filePath = currentPath.isEmpty ? name : "\(currentPath)/\(name)"
        print("SMBService: Creating file at path: \(filePath)")

        do {
            // Try to create an empty file by uploading empty data
            let emptyData = Data()
            try await smbClient.upload(content: emptyData, path: filePath)
            print("SMBService: File created successfully")

            await loadFiles() // Refresh the file list
        } catch let uploadError {
            print("SMBService: Upload failed, trying alternative method: \(uploadError)")

            // Alternative: Try creating a file with minimal content
            do {
                let minimalData = " ".data(using: .utf8) ?? Data()
                try await smbClient.upload(content: minimalData, path: filePath)
                print("SMBService: File created with alternative method")

                await loadFiles() // Refresh the file list
            } catch let alternativeError {
                print("SMBService: Alternative method also failed: \(alternativeError)")
                throw uploadError // Throw original error
            }
        }
    }

    func deleteFile(_ file: SMBFile) async throws {
        guard let smbClient = smbClient else {
            throw SMBError.notConnected
        }

        // Note: SMBClient might not have a direct delete method in the current version
        // This would need to be implemented based on the available API
        // For now, we'll throw an error
        throw SMBError.permissionDenied

        // TODO: Implement file deletion when SMBClient API supports it
        // await loadFiles() // Refresh the file list
    }
}
