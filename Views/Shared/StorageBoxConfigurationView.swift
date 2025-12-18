//
//  StorageBoxConfigurationView.swift
//  files
//
//  Created by Schötex IT-Solutions GmbH on 18.12.25.
//

import SwiftUI
import SwiftData

struct StorageBoxConfigurationView: View {
    var onConnect: ((StorageBoxCredential) -> Void)?

    var body: some View {
#if os(macOS)
        StorageBoxConfigurationView_macOS(onConnect: onConnect)
#elseif os(iOS)
    #if targetEnvironment(macCatalyst)
        StorageBoxConfigurationView_iPadOS(onConnect: onConnect)
    #else
        StorageBoxConfigurationView_iOS(onConnect: onConnect)
    #endif
#endif
    }
}

#Preview {
    StorageBoxConfigurationView()
        .modelContainer(for: StorageBoxCredential.self, inMemory: true)
}

#Preview("File Browser") {
    FileBrowserView(credential: StorageBoxCredential(
        server: "demo.server.com",
        username: "demo",
        password: "demo",
        sambaShare: "share",
        sshPort: 22
    ))
    .modelContainer(for: StorageBoxCredential.self, inMemory: true)
}
