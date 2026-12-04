import Metal
import MetalFX

guard let device = MTLCreateSystemDefaultDevice() else {
    fatalError("Metal device unavailable")
}

print("Device: \(device.name)")
print("Metal 4: \(device.supportsFamily(.metal4))")
print("Unified memory: \(device.hasUnifiedMemory)")
print("Recommended GPU working set (bytes): \(device.recommendedMaxWorkingSetSize)")
print("MetalFX spatial: \(MTLFXSpatialScalerDescriptor.supportsDevice(device))")
print("MetalFX temporal: \(MTLFXTemporalScalerDescriptor.supportsDevice(device))")
