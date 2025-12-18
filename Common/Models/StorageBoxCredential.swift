//
 //  StorageBoxCredential.swift
 //  files
 //
 //  Created by Schötex IT-Solutions GmbH on 18.12.25.
 //

 import Foundation
 import SwiftData

@Model
final class StorageBoxCredential {
    var id: UUID
    var server: String
    var username: String
    var password: String
    var sambaShare: String
    var sshPort: Int

    init(id: UUID = UUID(), server: String = "", username: String = "", password: String = "", sambaShare: String = "", sshPort: Int = 22) {
        self.id = id
        self.server = server
        self.username = username
        self.password = password
        self.sambaShare = sambaShare
        self.sshPort = sshPort
    }
}
