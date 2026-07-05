import CoreData
import Testing
@testable import TaleUntold

struct PersistenceMigrationConfigTests {

    @Test func persistentStoreEnablesLightweightMigration() {
        let persistence = PersistenceController(inMemory: false)
        let description = persistence.container.persistentStoreDescriptions.first

        #expect(description?.shouldMigrateStoreAutomatically == true)
        #expect(description?.shouldInferMappingModelAutomatically == true)
    }
}
