#define COBJMACROS
#include <windows.h>
#include <initguid.h>
#include <mmdeviceapi.h>
#include <audioclient.h>
#include <mmreg.h>
#include <stdio.h>

int main(void)
{
    IMMDeviceEnumerator *enumerator = NULL;
    IMMDevice *endpoint = NULL;
    IAudioClient *client = NULL;
    WAVEFORMATEX *format = NULL;

    HRESULT hr = CoInitializeEx(NULL, COINIT_MULTITHREADED);
    if (FAILED(hr)) return 1;

    hr = CoCreateInstance(&CLSID_MMDeviceEnumerator, NULL, CLSCTX_INPROC_SERVER,
                          &IID_IMMDeviceEnumerator, (void **)&enumerator);
    if (SUCCEEDED(hr))
        hr = IMMDeviceEnumerator_GetDefaultAudioEndpoint(enumerator, eRender, eMultimedia, &endpoint);
    if (SUCCEEDED(hr))
        hr = IMMDevice_Activate(endpoint, &IID_IAudioClient, CLSCTX_ALL, NULL, (void **)&client);
    if (SUCCEEDED(hr))
        hr = IAudioClient_GetMixFormat(client, &format);

    if (SUCCEEDED(hr)) {
        printf("WASAPI output: %u Hz, %u channels, %u bits\n",
               (unsigned int)format->nSamplesPerSec, format->nChannels, format->wBitsPerSample);
        if (format->wFormatTag == WAVE_FORMAT_EXTENSIBLE
            && format->cbSize >= sizeof(WAVEFORMATEXTENSIBLE) - sizeof(WAVEFORMATEX)) {
            const WAVEFORMATEXTENSIBLE *extended = (const WAVEFORMATEXTENSIBLE *)format;
            printf("WASAPI channel mask: 0x%08lx\n", (unsigned long)extended->dwChannelMask);
        }
    } else {
        fprintf(stderr, "WASAPI mix format query failed: %#lx\n", (unsigned long)hr);
    }

    CoTaskMemFree(format);
    if (client) IAudioClient_Release(client);
    if (endpoint) IMMDevice_Release(endpoint);
    if (enumerator) IMMDeviceEnumerator_Release(enumerator);
    CoUninitialize();
    return FAILED(hr) ? 1 : 0;
}
