#include <windows.h>
#include <stdio.h>
#include <wchar.h>

int main(void)
{
    const wchar_t value[] = L"Warframe \x041f\x0440\x043e\x0432\x0435\x0440\x043a\x0430";
    wchar_t result[64];
    DWORD size = sizeof(result);
    HKEY key;
    LONG status = RegCreateKeyExW(HKEY_CURRENT_USER, L"Software\\WarframePortSmoke",
                                  0, NULL, 0, KEY_SET_VALUE | KEY_QUERY_VALUE, NULL, &key, NULL);
    if (status != ERROR_SUCCESS) return 1;
    status = RegSetValueExW(key, L"Unicode", 0, REG_SZ, (const BYTE *)value, sizeof(value));
    if (status == ERROR_SUCCESS)
        status = RegQueryValueExW(key, L"Unicode", NULL, NULL, (BYTE *)result, &size);
    RegCloseKey(key);
    RegDeleteKeyW(HKEY_CURRENT_USER, L"Software\\WarframePortSmoke");
    if (status != ERROR_SUCCESS || size != sizeof(value) || wcscmp(value, result)) return 2;
    printf("Win32 smoke: %zu-bit, Unicode registry round trip passed\n", 8 * sizeof(void *));
    return 0;
}
