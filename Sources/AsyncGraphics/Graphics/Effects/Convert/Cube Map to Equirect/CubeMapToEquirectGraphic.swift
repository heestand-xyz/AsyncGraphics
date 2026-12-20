//
//  CubeMapToEquirectGraphic.swift
//  AsyncGraphics
//
//  Created by Anton Heestand on 2026-09-02.
//

import Foundation
import SwiftUI
import CoreGraphics

extension CodableGraphic.Effect.Convert {

    @GraphicMacro
    public final class CubeMapToEquirect: ConvertEffectGraphicProtocol {

        public var docsResource: LocalizedStringResource? {
            .ag("docs.graphic.effect.convert.cubeMapToEquirect")
        }

        public var tagResources: [LocalizedStringResource] {
            [
                .ag("tag.cubeMap"),
                .ag("tag.equirectangular"),
                .ag("tag.panorama"),
                .ag("tag.cross"),
                .ag("tag.skybox"),
                .ag("tag.360"),
            ]
        }

        public var inside: GraphicMetadata<Bool> = .init(
            value: .fixed(false),
            documentation: .localized("docs.graphic.effect.convert.cubeMapToEquirect.property.inside"))

        public func render(
            with graphic: Graphic,
            options: Graphic.EffectOptions = []
        ) async throws -> Graphic {

            try await graphic.cubeMapToEquirect(
                inside: inside.value.eval(at: graphic.resolution),
                options: options
            )
        }

        @VariantMacro
        public enum Variant: String, GraphicVariant {
            case regular
        }
    }
}
