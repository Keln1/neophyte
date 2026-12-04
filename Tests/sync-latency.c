#include <windows.h>
#include <stdio.h>

enum { iterations = 20000, warmup = 1000 };

struct channel
{
    HANDLE request;
    HANDLE reply;
};

static DWORD WINAPI respond(void *parameter)
{
    const struct channel *channel = parameter;

    for (unsigned int i = 0; i < warmup + iterations; ++i)
    {
        if (WaitForSingleObjectEx(channel->request, 1000, TRUE) != WAIT_OBJECT_0
            || !SetEvent(channel->reply))
            return 1;
    }
    return 0;
}

static BOOL round_trip(const struct channel *channel)
{
    return SetEvent(channel->request)
        && WaitForSingleObjectEx(channel->reply, 1000, TRUE) == WAIT_OBJECT_0;
}

int main(void)
{
    const struct channel channel = {CreateEventW(NULL, FALSE, FALSE, NULL),
                                    CreateEventW(NULL, FALSE, FALSE, NULL)};
    LARGE_INTEGER start, end, frequency;
    DWORD status = 1;
    HANDLE worker;

    if (!channel.request || !channel.reply || !QueryPerformanceFrequency(&frequency))
        return 1;
    worker = CreateThread(NULL, 0, respond, (void *)&channel, 0, NULL);
    if (!worker) return 1;

    for (unsigned int i = 0; i < warmup; ++i)
        if (!round_trip(&channel)) return 1;
    QueryPerformanceCounter(&start);
    for (unsigned int i = 0; i < iterations; ++i)
        if (!round_trip(&channel)) return 1;
    QueryPerformanceCounter(&end);

    if (WaitForSingleObject(worker, 1000) != WAIT_OBJECT_0
        || !GetExitCodeThread(worker, &status) || status)
        return 1;
    CloseHandle(worker);
    CloseHandle(channel.reply);
    CloseHandle(channel.request);

    printf("%.3f\n", (double)(end.QuadPart - start.QuadPart) * 1000000.0 /
                         (double)frequency.QuadPart / iterations);
    return 0;
}
