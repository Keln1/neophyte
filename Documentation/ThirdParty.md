# Third-party components

The beta disk image ships the open-source Wine runtime built from CodeWeavers'
CrossOver 26.3.0 source release, with local patches and changes derived from Recall.

- [CodeWeavers source releases](https://www.codeweavers.com/crossover/source).
  Wine's license texts are in `Neophyte.app/Contents/Resources/Wine/share/licenses/wine`.
- Recall attribution and license are in
  [WinePatches/Recall](../WinePatches/Recall).
- The bundled FreeType, GMP, Nettle, and GnuTLS license texts are under
  `Neophyte.app/Contents/Resources/Wine/share/licenses`.
- The DMG's `Sources` folder contains the upstream source archives, local
  patches, and build scripts for the bundled components.

Apple's graphics runtime is imported locally from the evaluation image
supplied by the user. The DMG contains no Apple graphics runtime, Warframe
installer, game files, or account data.

The upstream licenses apply to their respective components. No new license
has been selected for Neophyte's own code or artwork.

Neophyte 1.0 includes [Sparkle](https://sparkle-project.org/) for app
updates. Its notice is bundled at
`Neophyte.app/Contents/Resources/Sparkle-LICENSE.txt`.
