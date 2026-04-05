import MetalKit
import simd
import Cleo3DCore

/// Metal renderer for the 3D viewport.
/// Handles rendering of avatar, garment meshes, grid, seams, and selection highlights.
final class Renderer: NSObject, MTKViewDelegate {
    let device: MTLDevice
    let commandQueue: MTLCommandQueue

    // Pipeline states
    private var litPipeline: MTLRenderPipelineState!
    private var flatPipeline: MTLRenderPipelineState!
    private var gridPipeline: MTLRenderPipelineState!

    private var depthState: MTLDepthStencilState!

    // Camera
    let camera = OrbitalCamera()

    // Scene data (updated from main thread)
    var avatarVertexBuffer: MTLBuffer?
    var avatarIndexBuffer: MTLBuffer?
    var avatarIndexCount: Int = 0

    var gridVertexBuffer: MTLBuffer?
    var gridVertexCount: Int = 0

    var garmentBuffers: [(vertexBuffer: MTLBuffer, indexBuffer: MTLBuffer, indexCount: Int, color: SIMD4<Float>)] = []

    // Light
    var lightDirection = normalize(Point3D(-0.5, -1.0, -0.3))

    init?(metalView: MTKView) {
        guard let device = MTLCreateSystemDefaultDevice() else {
            print("Metal is not supported on this device")
            return nil
        }
        self.device = device
        guard let queue = device.makeCommandQueue() else { return nil }
        self.commandQueue = queue

        super.init()

        metalView.device = device
        metalView.colorPixelFormat = .bgra8Unorm_srgb
        metalView.depthStencilPixelFormat = .depth32Float
        metalView.clearColor = MTLClearColor(red: 0.12, green: 0.12, blue: 0.14, alpha: 1.0)
        metalView.delegate = self
        metalView.preferredFramesPerSecond = 60

        buildPipelines(metalView: metalView)
        buildDepthState()
        buildGrid()
    }

    // MARK: - Pipeline Setup

    private func buildPipelines(metalView: MTKView) {
        guard let library = device.makeDefaultLibrary() else {
            print("Failed to create Metal library")
            return
        }

        let vertexDescriptor = MTLVertexDescriptor()
        // Position
        vertexDescriptor.attributes[0].format = .float3
        vertexDescriptor.attributes[0].offset = 0
        vertexDescriptor.attributes[0].bufferIndex = 0
        // Normal
        vertexDescriptor.attributes[1].format = .float3
        vertexDescriptor.attributes[1].offset = MemoryLayout<Float>.size * 3
        vertexDescriptor.attributes[1].bufferIndex = 0
        // TexCoord
        vertexDescriptor.attributes[2].format = .float2
        vertexDescriptor.attributes[2].offset = MemoryLayout<Float>.size * 6
        vertexDescriptor.attributes[2].bufferIndex = 0
        vertexDescriptor.layouts[0].stride = MemoryLayout<Float>.size * 8

        // Lit pipeline (for meshes)
        let litDesc = MTLRenderPipelineDescriptor()
        litDesc.vertexFunction = library.makeFunction(name: "vertex_main")
        litDesc.fragmentFunction = library.makeFunction(name: "fragment_lit")
        litDesc.colorAttachments[0].pixelFormat = metalView.colorPixelFormat
        litDesc.depthAttachmentPixelFormat = metalView.depthStencilPixelFormat
        // No vertex descriptor — we use buffer binding directly
        do {
            litPipeline = try device.makeRenderPipelineState(descriptor: litDesc)
        } catch {
            print("Failed to create lit pipeline: \(error)")
        }

        // Flat pipeline (for wireframe, lines)
        let flatDesc = MTLRenderPipelineDescriptor()
        flatDesc.vertexFunction = library.makeFunction(name: "vertex_main")
        flatDesc.fragmentFunction = library.makeFunction(name: "fragment_flat")
        flatDesc.colorAttachments[0].pixelFormat = metalView.colorPixelFormat
        flatDesc.depthAttachmentPixelFormat = metalView.depthStencilPixelFormat
        flatDesc.colorAttachments[0].isBlendingEnabled = true
        flatDesc.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
        flatDesc.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
        do {
            flatPipeline = try device.makeRenderPipelineState(descriptor: flatDesc)
        } catch {
            print("Failed to create flat pipeline: \(error)")
        }

        // Grid pipeline
        let gridDesc = MTLRenderPipelineDescriptor()
        gridDesc.vertexFunction = library.makeFunction(name: "vertex_main")
        gridDesc.fragmentFunction = library.makeFunction(name: "fragment_grid")
        gridDesc.colorAttachments[0].pixelFormat = metalView.colorPixelFormat
        gridDesc.depthAttachmentPixelFormat = metalView.depthStencilPixelFormat
        gridDesc.colorAttachments[0].isBlendingEnabled = true
        gridDesc.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
        gridDesc.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
        do {
            gridPipeline = try device.makeRenderPipelineState(descriptor: gridDesc)
        } catch {
            print("Failed to create grid pipeline: \(error)")
        }
    }

    private func buildDepthState() {
        let desc = MTLDepthStencilDescriptor()
        desc.depthCompareFunction = .less
        desc.isDepthWriteEnabled = true
        depthState = device.makeDepthStencilState(descriptor: desc)
    }

    // MARK: - Grid

    private func buildGrid() {
        // Generate grid lines on XZ plane (Y=0)
        var vertices: [Float] = []
        let extent: Float = 200
        let step: Float = 10

        for i in stride(from: -extent, through: extent, by: step) {
            // Lines along X
            vertices.append(contentsOf: [
                -extent, 0, i,  0, 1, 0,  0, 0,  // position, normal, uv
                 extent, 0, i,  0, 1, 0,  1, 0,
            ])
            // Lines along Z
            vertices.append(contentsOf: [
                i, 0, -extent,  0, 1, 0,  0, 0,
                i, 0,  extent,  0, 1, 0,  0, 1,
            ])
        }

        gridVertexCount = vertices.count / 8
        gridVertexBuffer = device.makeBuffer(
            bytes: vertices,
            length: vertices.count * MemoryLayout<Float>.size,
            options: .storageModeShared
        )
    }

    // MARK: - Mesh Upload

    /// Upload a triangle mesh to GPU buffers
    func uploadMesh(_ mesh: TriangleMesh) -> (vertexBuffer: MTLBuffer, indexBuffer: MTLBuffer, indexCount: Int)? {
        guard !mesh.positions.isEmpty, !mesh.indices.isEmpty else { return nil }

        // Interleave vertex data: [position(3), normal(3), uv(2)] per vertex
        var vertexData: [Float] = []
        for i in mesh.positions.indices {
            let p = mesh.positions[i]
            let n = i < mesh.normals.count ? mesh.normals[i] : Normal3D(0, 1, 0)
            let uv = i < mesh.uvs.count ? mesh.uvs[i] : TexCoord.zero
            vertexData.append(contentsOf: [p.x, p.y, p.z, n.x, n.y, n.z, uv.x, uv.y])
        }

        guard let vb = device.makeBuffer(
            bytes: vertexData,
            length: vertexData.count * MemoryLayout<Float>.size,
            options: .storageModeShared
        ) else { return nil }

        guard let ib = device.makeBuffer(
            bytes: mesh.indices,
            length: mesh.indices.count * MemoryLayout<UInt32>.size,
            options: .storageModeShared
        ) else { return nil }

        return (vb, ib, mesh.indices.count)
    }

    /// Update avatar mesh
    func updateAvatar(_ mesh: TriangleMesh) {
        if let buffers = uploadMesh(mesh) {
            avatarVertexBuffer = buffers.vertexBuffer
            avatarIndexBuffer = buffers.indexBuffer
            avatarIndexCount = buffers.indexCount
        }
    }

    /// Update garment meshes
    func updateGarments(_ meshes: [(TriangleMesh, SIMD4<Float>)]) {
        garmentBuffers = meshes.compactMap { mesh, color in
            guard let buffers = uploadMesh(mesh) else { return nil }
            return (buffers.vertexBuffer, buffers.indexBuffer, buffers.indexCount, color)
        }
    }

    // MARK: - MTKViewDelegate

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        // Aspect ratio is handled in projection matrix
    }

    func draw(in view: MTKView) {
        guard let drawable = view.currentDrawable,
              let descriptor = view.currentRenderPassDescriptor,
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: descriptor)
        else { return }

        let aspect = Float(view.drawableSize.width / view.drawableSize.height)
        let viewMatrix = camera.viewMatrix
        let projMatrix = camera.projectionMatrix(aspect: aspect)

        encoder.setDepthStencilState(depthState)

        // Draw grid
        if let gridVB = gridVertexBuffer, gridPipeline != nil {
            encoder.setRenderPipelineState(gridPipeline)
            var uniforms = makeUniforms(
                model: matrix_identity_float4x4,
                view: viewMatrix,
                projection: projMatrix,
                color: SIMD4<Float>(0.3, 0.3, 0.3, 0.5)
            )
            encoder.setVertexBuffer(gridVB, offset: 0, index: 0)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.size, index: 1)
            encoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.size, index: 1)
            encoder.drawPrimitives(type: .line, vertexStart: 0, vertexCount: gridVertexCount)
        }

        // Draw avatar
        if let avatarVB = avatarVertexBuffer, let avatarIB = avatarIndexBuffer, litPipeline != nil {
            encoder.setRenderPipelineState(litPipeline)
            var uniforms = makeUniforms(
                model: matrix_identity_float4x4,
                view: viewMatrix,
                projection: projMatrix,
                color: SIMD4<Float>(0.65, 0.60, 0.58, 1.0) // Skin tone
            )
            encoder.setVertexBuffer(avatarVB, offset: 0, index: 0)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.size, index: 1)
            encoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.size, index: 1)
            encoder.drawIndexedPrimitives(
                type: .triangle,
                indexCount: avatarIndexCount,
                indexType: .uint32,
                indexBuffer: avatarIB,
                indexBufferOffset: 0
            )
        }

        // Draw garment pieces
        if litPipeline != nil {
            encoder.setRenderPipelineState(litPipeline)
            for garment in garmentBuffers {
                var uniforms = makeUniforms(
                    model: matrix_identity_float4x4,
                    view: viewMatrix,
                    projection: projMatrix,
                    color: garment.color
                )
                encoder.setVertexBuffer(garment.vertexBuffer, offset: 0, index: 0)
                encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.size, index: 1)
                encoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.size, index: 1)
                encoder.drawIndexedPrimitives(
                    type: .triangle,
                    indexCount: garment.indexCount,
                    indexType: .uint32,
                    indexBuffer: garment.indexBuffer,
                    indexBufferOffset: 0
                )
            }
        }

        encoder.endEncoding()
        commandBuffer.present(drawable)
        commandBuffer.commit()
    }

    // MARK: - Uniform helpers

    /// Uniform struct matching ShaderTypes.h
    struct Uniforms {
        var modelMatrix: Matrix4x4
        var viewMatrix: Matrix4x4
        var projectionMatrix: Matrix4x4
        var normalMatrix: simd_float3x3
        var lightDirection: Point3D
        var cameraPosition: Point3D
        var color: SIMD4<Float>
        var wireframeOverlay: Float
    }

    private func makeUniforms(
        model: Matrix4x4,
        view: Matrix4x4,
        projection: Matrix4x4,
        color: SIMD4<Float>
    ) -> Uniforms {
        // Extract 3x3 normal matrix from model matrix
        let m3 = simd_float3x3(columns: (
            SIMD3<Float>(model.columns.0.x, model.columns.0.y, model.columns.0.z),
            SIMD3<Float>(model.columns.1.x, model.columns.1.y, model.columns.1.z),
            SIMD3<Float>(model.columns.2.x, model.columns.2.y, model.columns.2.z)
        ))

        return Uniforms(
            modelMatrix: model,
            viewMatrix: view,
            projectionMatrix: projection,
            normalMatrix: m3.inverse.transpose,
            lightDirection: lightDirection,
            cameraPosition: camera.position,
            color: color,
            wireframeOverlay: 0
        )
    }
}
