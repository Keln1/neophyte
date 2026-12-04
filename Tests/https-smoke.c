#include <windows.h>
#include <winhttp.h>
#include <stdio.h>

int main(void)
{
    HINTERNET session = WinHttpOpen(L"Warframe Port smoke test", WINHTTP_ACCESS_TYPE_NO_PROXY,
                                   WINHTTP_NO_PROXY_NAME, WINHTTP_NO_PROXY_BYPASS, 0);
    HINTERNET connection = NULL;
    HINTERNET request = NULL;
    const char *operation = "WinHttpOpen";
    DWORD status = 0;
    DWORD size = sizeof(status);
    int result = 1;

    if (!session) goto done;
    operation = "WinHttpSetTimeouts";
    if (!WinHttpSetTimeouts(session, 5000, 5000, 10000, 10000)) goto done;
    operation = "WinHttpConnect";
    connection = WinHttpConnect(session, L"content.warframe.com", INTERNET_DEFAULT_HTTPS_PORT, 0);
    if (!connection) goto done;
    operation = "WinHttpOpenRequest";
    request = WinHttpOpenRequest(connection, L"HEAD", L"/dl/Warframe.msi", NULL,
                                 WINHTTP_NO_REFERER, WINHTTP_DEFAULT_ACCEPT_TYPES,
                                 WINHTTP_FLAG_SECURE);
    if (!request) goto done;
    operation = "WinHttpSendRequest";
    if (!WinHttpSendRequest(request, WINHTTP_NO_ADDITIONAL_HEADERS, 0,
                            WINHTTP_NO_REQUEST_DATA, 0, 0, 0)) goto done;
    operation = "WinHttpReceiveResponse";
    if (!WinHttpReceiveResponse(request, NULL)) goto done;
    operation = "WinHttpQueryHeaders";
    if (!WinHttpQueryHeaders(request, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER,
                             WINHTTP_HEADER_NAME_BY_INDEX, &status, &size,
                             WINHTTP_NO_HEADER_INDEX)) goto done;

    printf("Warframe installer HTTPS: HTTP %lu\n", (unsigned long)status);
    result = status == 200 ? 0 : 2;
done:
    if (result == 1)
        fprintf(stderr, "%s failed (Win32 %lu)\n", operation, (unsigned long)GetLastError());
    if (request) WinHttpCloseHandle(request);
    if (connection) WinHttpCloseHandle(connection);
    if (session) WinHttpCloseHandle(session);
    return result;
}
