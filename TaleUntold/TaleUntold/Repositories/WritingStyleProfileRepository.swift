import Foundation

protocol WritingStyleProfileRepository {
    func bootstrapDefaults()
    func customProfileCount() throws -> Int
    func fetchAllProfiles(includeArchived: Bool) throws -> [WritingStyleProfile]
    func fetchProfile(id: UUID) throws -> WritingStyleProfile?
    func saveProfile(_ profile: WritingStyleProfile) throws
    func archiveProfile(id: UUID) throws
}
