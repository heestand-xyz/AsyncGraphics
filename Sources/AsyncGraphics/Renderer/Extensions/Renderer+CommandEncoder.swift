//
//  Created by Anton Heestand on 2022-04-21.
//

import Metal
import PixelColor

extension Renderer {
    
    static func commandEncoder(
        texture: MTLTexture,
        secondaryColorTexture: MTLTexture? = nil,
        depthTexture: MTLTexture? = nil,
        stencil: Bool = false,
        clearColor: PixelColor = .clear,
        commandBuffer: MTLCommandBuffer
    ) throws -> MTLRenderCommandEncoder {
        let renderPassDescriptor = MTLRenderPassDescriptor()
        renderPassDescriptor.colorAttachments[0].texture = texture
        if let secondaryColorTexture {
            let attachment = renderPassDescriptor.colorAttachments[1]!
            attachment.texture = secondaryColorTexture
            attachment.loadAction = .dontCare
            attachment.storeAction = .store
        }
        renderPassDescriptor.colorAttachments[0].loadAction = .clear
        renderPassDescriptor.colorAttachments[0].clearColor = MTLClearColor(red: clearColor.red, green: clearColor.green, blue: clearColor.blue, alpha: clearColor.opacity)
        if let depthTexture: MTLTexture {
            renderPassDescriptor.depthAttachment.texture = depthTexture
            renderPassDescriptor.depthAttachment.loadAction = .clear
            renderPassDescriptor.depthAttachment.clearDepth = 1.0
            if stencil {
                renderPassDescriptor.stencilAttachment.texture = depthTexture
                renderPassDescriptor.stencilAttachment.loadAction = .clear
                renderPassDescriptor.stencilAttachment.clearStencil = 0                
            }
        }
        guard let commandEncoder: MTLRenderCommandEncoder = commandBuffer.makeRenderCommandEncoder(descriptor: renderPassDescriptor) else {
            throw RendererError.failedToMakeCommandEncoder
        }
        return commandEncoder
    }
}
