//
//  ContentView.swift
//  files
//
//  Created by Schötex IT-Solutions GmbH on 18.12.25.
//

import SwiftUI

struct ContentView: View {
    @State private var selectedCredential: StorageBoxCredential?
    @State private var isShowingFileBrowser = false

    var body: some View {
        NavigationStack {
            StorageBoxConfigurationView(onConnect: { credential in
                selectedCredential = credential
                isShowingFileBrowser = true
            })
            .navigationDestination(isPresented: $isShowingFileBrowser) {
                if let credential = selectedCredential {
                    FileBrowserView(credential: credential)
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
