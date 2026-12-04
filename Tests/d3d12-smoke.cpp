#include <windows.h>
#include <d3d12.h>
#include <wrl/client.h>
#include <cstdio>

using Microsoft::WRL::ComPtr;

static bool check(HRESULT result, const char* operation)
{
    if (SUCCEEDED(result)) return true;
    std::fprintf(stderr, "%s failed (0x%08lx)\n", operation,
                 static_cast<unsigned long>(result));
    return false;
}

static bool record_clear(ID3D12Device* device, ID3D12GraphicsCommandList* list,
                         ComPtr<ID3D12Resource>& color, ComPtr<ID3D12Resource>& readback,
                         ComPtr<ID3D12DescriptorHeap>& rtvHeap)
{
    D3D12_RESOURCE_DESC texture{};
    texture.Dimension = D3D12_RESOURCE_DIMENSION_TEXTURE2D;
    texture.Width = 4;
    texture.Height = 4;
    texture.DepthOrArraySize = 1;
    texture.MipLevels = 1;
    texture.Format = DXGI_FORMAT_R8G8B8A8_UNORM;
    texture.SampleDesc.Count = 1;
    texture.Flags = D3D12_RESOURCE_FLAG_ALLOW_RENDER_TARGET;
    D3D12_HEAP_PROPERTIES heap{};
    heap.Type = D3D12_HEAP_TYPE_DEFAULT;
    heap.CreationNodeMask = heap.VisibleNodeMask = 1;
    if (!check(device->CreateCommittedResource(&heap, D3D12_HEAP_FLAG_NONE, &texture,
                                               D3D12_RESOURCE_STATE_RENDER_TARGET,
                                               nullptr, IID_PPV_ARGS(&color)), "Create render target"))
        return false;

    D3D12_DESCRIPTOR_HEAP_DESC rtvDescription{};
    rtvDescription.Type = D3D12_DESCRIPTOR_HEAP_TYPE_RTV;
    rtvDescription.NumDescriptors = 1;
    if (!check(device->CreateDescriptorHeap(&rtvDescription, IID_PPV_ARGS(&rtvHeap)), "Create RTV heap"))
        return false;
    const auto rtv = rtvHeap->GetCPUDescriptorHandleForHeapStart();
    device->CreateRenderTargetView(color.Get(), nullptr, rtv);

    D3D12_TEXTURE_COPY_LOCATION output{};
    output.Type = D3D12_TEXTURE_COPY_TYPE_PLACED_FOOTPRINT;
    UINT64 size = 0;
    device->GetCopyableFootprints(&texture, 0, 1, 0, &output.PlacedFootprint, nullptr, nullptr, &size);
    D3D12_RESOURCE_DESC buffer{};
    buffer.Dimension = D3D12_RESOURCE_DIMENSION_BUFFER;
    buffer.Width = size;
    buffer.Height = buffer.DepthOrArraySize = buffer.MipLevels = buffer.SampleDesc.Count = 1;
    buffer.Layout = D3D12_TEXTURE_LAYOUT_ROW_MAJOR;
    heap.Type = D3D12_HEAP_TYPE_READBACK;
    if (!check(device->CreateCommittedResource(&heap, D3D12_HEAP_FLAG_NONE, &buffer,
                                               D3D12_RESOURCE_STATE_COPY_DEST,
                                               nullptr, IID_PPV_ARGS(&readback)), "Create readback buffer"))
        return false;

    const float green[] = {0, 1, 0, 1};
    list->ClearRenderTargetView(rtv, green, 0, nullptr);
    D3D12_RESOURCE_BARRIER barrier{};
    barrier.Type = D3D12_RESOURCE_BARRIER_TYPE_TRANSITION;
    barrier.Transition.pResource = color.Get();
    barrier.Transition.StateBefore = D3D12_RESOURCE_STATE_RENDER_TARGET;
    barrier.Transition.StateAfter = D3D12_RESOURCE_STATE_COPY_SOURCE;
    list->ResourceBarrier(1, &barrier);
    D3D12_TEXTURE_COPY_LOCATION input{};
    input.pResource = color.Get();
    input.Type = D3D12_TEXTURE_COPY_TYPE_SUBRESOURCE_INDEX;
    output.pResource = readback.Get();
    list->CopyTextureRegion(&output, 0, 0, 0, &input, nullptr);
    return check(list->Close(), "Close command list");
}

int main()
{
    ComPtr<ID3D12Device> device;
    if (!check(D3D12CreateDevice(nullptr, D3D_FEATURE_LEVEL_11_0, IID_PPV_ARGS(&device)),
               "D3D12CreateDevice")) return 1;

    ComPtr<ID3D12CommandQueue> queue;
    D3D12_COMMAND_QUEUE_DESC description{};
    description.Type = D3D12_COMMAND_LIST_TYPE_DIRECT;
    if (!check(device->CreateCommandQueue(&description, IID_PPV_ARGS(&queue)),
               "CreateCommandQueue")) return 1;

    ComPtr<ID3D12Fence> fence;
    if (!check(device->CreateFence(0, D3D12_FENCE_FLAG_NONE, IID_PPV_ARGS(&fence)),
               "CreateFence")) return 1;
    ComPtr<ID3D12CommandAllocator> allocator;
    if (!check(device->CreateCommandAllocator(description.Type, IID_PPV_ARGS(&allocator)),
               "CreateCommandAllocator")) return 1;
    ComPtr<ID3D12GraphicsCommandList> list;
    if (!check(device->CreateCommandList(0, description.Type, allocator.Get(), nullptr, IID_PPV_ARGS(&list)),
               "CreateCommandList")) return 1;
    ComPtr<ID3D12Resource> color, readback;
    ComPtr<ID3D12DescriptorHeap> rtvHeap;
    if (!record_clear(device.Get(), list.Get(), color, readback, rtvHeap)) return 1;
    ID3D12CommandList* commands[] = {list.Get()};
    queue->ExecuteCommandLists(1, commands);
    if (!check(queue->Signal(fence.Get(), 1), "Signal")) return 1;

    HANDLE completion = CreateEventW(nullptr, FALSE, FALSE, nullptr);
    if (!completion) return 1;
    bool signaled = check(fence->SetEventOnCompletion(1, completion), "SetEventOnCompletion")
                 && WaitForSingleObject(completion, 5000) == WAIT_OBJECT_0;
    CloseHandle(completion);
    if (!signaled || fence->GetCompletedValue() != 1
        || !check(device->GetDeviceRemovedReason(), "GetDeviceRemovedReason")) {
        std::fputs("D3D12 fence did not reach the expected value.\n", stderr);
        return 1;
    }

    const D3D12_RANGE pixel_range{0, 4};
    void* bytes = nullptr;
    if (!check(readback->Map(0, &pixel_range, &bytes), "Read back render target")) return 1;
    const auto* rgba = static_cast<const unsigned char*>(bytes);
    bool green = rgba[0] == 0 && rgba[1] == 255 && rgba[2] == 0 && rgba[3] == 255;
    const D3D12_RANGE unwritten{0, 0};
    readback->Unmap(0, &unwritten);
    if (!green) {
        std::fputs("D3D12 pixel readback differs from the clear color.\n", stderr);
        return 1;
    }

    std::puts("D3D12 smoke: rendered a green target and verified GPU readback");
    return 0;
}
