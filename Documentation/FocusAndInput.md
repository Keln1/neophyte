# Focus, high-resolution mouse input and upscaling

The previous Warframe run lost focus in exclusive fullscreen and called
`SetFullscreenState(false)`. Wine reported a minimized window and Warframe
resized the DX12 swap chain. No subsequent activation was logged in that run.
Switching to 3024×1964 also changed the window size during the display transition.

The evaluation profile now starts in borderless mode. The game keeps its
existing fullscreen size preferences for future use. The previous EE.cfg and
MacDriver are retained under `.build/warframe-evaluation/backups/focus-and-input`.
A later launch recorded focus loss and reacquisition without the earlier
exclusive-mode minimize sequence. That observation does not establish
reliability across repeated desktop switches.

The new MacDriver builds the canvas prerequisite, mouselook and activation
patches from [Recall 878223c](https://github.com/AsherJN/recall/tree/878223c44cb9edbb3da8c0fb76ff93a3f321353d).
The game opts into high-precision relative input by executable name and
requests the HID input source, with the driver's fallback path available.
A physical mouse test at native 3024×1964 is pending. The observed
borderless swap chain was 1512×982.

The local evaluation runtime uses Apple's GPTK 4.0 beta 3 NVAPI and NGX
components. `BuildScripts/prepare-metalfx.sh` installs them from the imported
Apple image and backs up the replaced prefix modules. The client reported
that NGX and DLSS initialized successfully on DX12. To confirm the
upscaler is active, select DLSS in the game's video settings and verify the
runtime trace while rendering frames. No performance gain has been measured.

The direct test launch reads the language selected in the official launcher.
Desktop switching, display resolution, and upscaling can be validated
independently during the next gameplay session.
