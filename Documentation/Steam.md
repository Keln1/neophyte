# Steam login preview

**Play with Steam** is available when a compatible local Steam bridge is
present. Open Valve's Steam app and sign in there. Then choose **Play with
Steam** in Neophyte. Neophyte opens the official Warframe Launcher in Steam
mode using the same game files and a separate Steam-specific launcher
settings key. Any account linking takes place in Warframe.

The local preview uses the Valve-signed x86-64 slice of the installed Mac
Steam client, two Wine modules built from Proton's lsteamclient, and the
Steam shim and forwarder from Warzag. The local bridge files live under
`steam-bridge` in Neophyte's data folder. The DMG does not contain them.
The existing **Play** path continues to open the standalone launcher.

In a disposable prefix, the x86-64 probe loaded Valve's macOS Steam client
through Wine and requested the SteamClient023 interface.
A test executable confirmed the launcher is opened with the Steam app ID,
Steam registry mode, and the classic launcher flag. The probe did not sign
in or start a Steam game session. Warframe account authentication has not
been tested.

[Warzag bridge and component licenses](https://github.com/MAlMazrou/warzag/tree/8a941d114b88c280559f54b85a33f575af767436/bridge)
