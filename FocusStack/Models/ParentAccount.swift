import Foundation
import SwiftData

@Model
final class ParentAccount {
    var id: UUID
    /// Token from Sign in with Apple — used to identify returning users.
    var appleUserIdentifier: String
    var createdAt: Date

    @Relationship(deleteRule: .cascade)
    var children: [ChildProfile] = []

    init(appleUserIdentifier: String) {
        self.id                  = UUID()
        self.appleUserIdentifier = appleUserIdentifier
        self.createdAt           = Date()
    }
}
