import XCTest
@testable import OfflineAIAssistant

final class OfflineAIAssistantTests: XCTestCase {
    func testDetectsImagePrefixes() {
        let view = ContentView()
        XCTAssertTrue(view.isImagePrompt("/image a cyberpunk lab"))
        XCTAssertTrue(view.isImagePrompt("generate an image of a robot arm"))
        XCTAssertTrue(view.isImagePrompt("create a picture of mount fuji"))
        XCTAssertFalse(view.isImagePrompt("explain slam in ros2"))
    }

    func testExtractsCleanImagePrompt() {
        let view = ContentView()
        let raw = "Generate an image   of a Dobot on a lab bench"
        let cleaned = view.extractCleanImagePrompt(from: raw, lower: raw.lowercased())
        XCTAssertEqual(cleaned, "of a Dobot on a lab bench")

        let slashRaw = "/image minimalist studio"
        let slashCleaned = view.extractCleanImagePrompt(from: slashRaw, lower: slashRaw.lowercased())
        XCTAssertEqual(slashCleaned, "minimalist studio")
    }

    @MainActor
    func testImageGeneratorInitialState() {
        let generator = ImageGenerator()
        XCTAssertNil(generator.generatedImage)
        XCTAssertFalse(generator.isGenerating)
        XCTAssertFalse(generator.statusMessage.isEmpty)
    }

    @MainActor
    func testContentViewConstructs() {
        let view = ContentView()
        XCTAssertNotNil(view.body)
    }
}
