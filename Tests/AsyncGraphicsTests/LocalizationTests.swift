import Foundation
import Testing
@testable import AsyncGraphics

struct LocalizationTests {
    private let en = Locale(identifier: "en")
    private let ja = Locale(identifier: "ja")

    @Test
    func graphicAndPropertyHelpResolvesInBothLanguages() throws {
        func check(_ graphic: any GraphicDocumentation, properties: [any AnyGraphicProperty]) {
            if let key = graphic.docsResource?.key {
                #expect(graphic.docs(in: en) != key)
                #expect(graphic.docs(in: ja) != key)
                #expect(graphic.docs(in: en) != graphic.docs(in: ja))
            }
            for property in properties {
                guard let key = property.docsResource?.key else { continue }
                #expect(property.docs(in: en) != key)
                #expect(property.docs(in: ja) != key)
                #expect(property.docs(in: en) != property.docs(in: ja))
            }
        }
        for type in CodableGraphicType.allCases {
            let graphic = type.instance()
            check(graphic, properties: try graphic.properties)
        }
        for type in CodableGraphic3DType.allCases {
            let graphic = type.instance()
            check(graphic, properties: try graphic.properties)
        }
        let mix = CodableGraphic.Effect.Color.ChannelMix()
        let red = try #require(try mix.properties.first { $0.key == "red" })
        #expect(red.docs(in: ja) == "赤チャンネルの出力に使う入力チャンネルです。")
        #expect(red.docs(in: en) == mix.red.docs(in: en))
    }

    @Test
    func searchTagsIncludeBothLanguages() {
        let mix = CodableGraphic.Effect.Color.ChannelMix()
        #expect(mix.tags(in: en) == ["Swizzle"])
        #expect(mix.tags(in: ja) == ["チャンネル入れ替え"])
        #expect(mix.searchTags == ["Swizzle", "チャンネル入れ替え"])
        let blur = CodableGraphic.Effect.Space.Blur()
        #expect(blur.searchTags.contains("Gaussian"))
        #expect(blur.searchTags.contains("ガウス"))
        #expect(Set(blur.searchTags).count == blur.searchTags.count)
    }

    @Test
    func metadataKeepsPlainEnglishAndCustomDocs() throws {
        let mix = CodableGraphic.Effect.Color.ChannelMix()
        let data: Data = try JSONEncoder().encode(mix.red)
        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: String])
        #expect(json["docs"] == "The source of the red channel.")
        let decoded = try JSONDecoder().decode(GraphicEnumMetadata<Graphic.ColorChannel>.self, from: data)
        #expect(decoded.docs == mix.red.docs(in: en))
        let custom = GraphicMetadata<Double>(docs: "My custom text")
        #expect(custom.docs(in: ja) == "My custom text")
        let encoded: Data = try JSONEncoder().encode(custom)
        let restored = try JSONDecoder().decode(GraphicMetadata<Double>.self, from: encoded)
        #expect(restored.docs == custom.docs)
    }

    @Test
    func localizedErrorsPreserveArguments() {
        let error = GraphicVideoPlayer.VideoPlayerError.videoNotFound(name: "試作 100%.mov")
        #expect(error.description(in: en) == "The video “試作 100%.mov” could not be found.")
        #expect(error.description(in: ja) == "ビデオ「試作 100%.mov」が見つかりませんでした。")
        let erased: any Error = error
        #expect(erased.localizedDescription == error.errorDescription)
        let capture = PhotoCaptureSequence.SequenceError.incompleteCapture(expected: 5, received: 3)
        #expect(capture.description(in: ja).contains("5枚のうち3枚"))
        #expect(capture.description(in: en).contains("3 of 5"))
#if os(iOS) || os(macOS)
        let nested = Graphic.PhotoCamera.PhotoCameraError.captureFailed(error)
        #expect(nested.description(in: ja).hasSuffix(error.description(in: ja)))
#endif
    }
}
