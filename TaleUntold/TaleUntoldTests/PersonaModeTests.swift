import Testing
@testable import TaleUntold

struct PersonaModeTests {

    @Test func aiWriterUsesLegacyStoredRawValue() {
        #expect(PersonaMode.aiWriter.rawValue == "scenario_writer")
        #expect(PersonaMode(rawValue: "scenario_writer") == .aiWriter)
    }

    @Test func memoirUsesLegacyStoredRawValue() {
        #expect(PersonaMode.memoir.rawValue == "author")
        #expect(PersonaMode(rawValue: "author") == .memoir)
    }

    @Test func memoirDisplayCopyIsUserFacing() {
        #expect(PersonaMode.memoir.displayName == "Memoir")
        #expect(PersonaMode.memoir.tagline == "Turn life moments into a coherent life story")
    }
}
