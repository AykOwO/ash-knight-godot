GLYPH:STATE 1.0 (Micro, free edition) - gothic pixel fonts by R-EqualsMe Studios
https://r-equalsme.itch.io

  Micro       8 px  UI, HUD numbers, labels, tooltips. Tabular figures.

Micro has 577 characters: Basic Latin, Latin-1, Latin Extended-A (Polish, Czech, Slovak,
Turkish İ ı ğ ş, Baltic, Hungarian ő ű, Maltese, Welsh, Esperanto, Sámi), plus Romanian ș ț and Azerbaijani Ə ə; punctuation
and currency (€ £ ¥ ₺ ₽ ₹ ₩ ₴ ₿), the full box-drawing and block-element set, arrows, shapes and 24 game symbols.
COVERAGE.md lists every character; it is generated from the font files.

WHAT'S IN THE FOLDER
  bmfont/glyphstate_micro.fnt
  bmfont/glyphstate_micro.png
  COVERAGE.md
  coverage_micro.png
  godot/glyph_state_micro/glyph_state_micro_theme.tres
  godot/glyph_state_micro/glyphstate_micro.tres
  LICENSE.txt
  README.txt
  ttf/glyphstate_micro.ttf

GODOT 4 (tested on Godot 4.7)
  1. Copy the godot/glyph_state_micro folder anywhere in your project.
  2. Use the theme: Project Settings > GUI > Theme > Custom = glyph_state_micro/glyph_state_micro_theme.tres
     or put it on any Control's Theme property.
     glyph_state_micro_theme.tres puts Micro at 8 px on every control.
  3. Keep sizes at whole multiples of the design size, or the pixels will be uneven:
       Micro      8 px, 16 px, 24 px, 32 px
  The .tres fonts already have anti-aliasing, hinting and subpixel positioning turned off. They were saved by
  Godot 4.7 and tested there; older Godot 4 versions may not open them. In that case use the TTF files with the
  import settings below.

  Using the TTF directly in Godot: select the .ttf, open the Import dock and set
  Antialiasing = None, Hinting = None, Subpixel Positioning = Disabled, Generate Mipmaps = off,
  Multichannel Signed Distance Field = off, then Reimport.

OTHER ENGINES
  TTF: set the font size to a whole multiple of the design size and turn anti-aliasing / smoothing off.
  BMFont: bmfont/ has the text .fnt format with a 1x PNG atlas and the kerning pairs.

LINE HEIGHT, ACCENTS AND BOX DRAWING
  Each face's line height already holds the accents on capitals (Micro 11 px at 8 px), so lines need
  no extra spacing; the theme sets Label line_spacing to 0.
  Box-drawing pieces, block elements, the figures 0-9 and U+2007 FIGURE SPACE all share one cell width
  (Micro 5 px at 1x), and every piece reaches the cell edge, so frames and tables join across characters and
  across lines (line spacing 0). Letters are proportional: build frames from box pieces, figures and figure
  spaces, and put words in their own Label.

GAME SYMBOLS
  Type them as the Unicode character, or use the private-use copy if your text pipeline strips emoji:
    heart           U+2665   private-use U+E000
    heart outline   U+2661   private-use U+E001
    skull           U+2620   private-use U+E002
    crossed swords  U+2694   private-use U+E003
    dagger          U+1F5E1   private-use U+E004
    shield          U+1F6E1   private-use U+E005
    key             U+1F511   private-use U+E006
    coin            U+1FA99   private-use U+E007
    potion          U+1F9EA   private-use U+E008
    star            U+2605   private-use U+E009
    star outline    U+2606   private-use U+E00A
    moon            U+263D   private-use U+E00B
    eye             U+1F441   private-use U+E00C
    candle          U+1F56F   private-use U+E00D
    hourglass       U+231B   private-use U+E00E
    lightning       U+26A1   private-use U+E00F
    flame           U+1F525   private-use U+E010
    cross           U+271D   private-use U+E011
    note            U+266A   private-use U+E012
    spade           U+2660   private-use U+E013
    club            U+2663   private-use U+E014
    diamond         U+2666   private-use U+E015
    skull           U+1F480   private-use U+E016
    gem             U+1F48E   private-use U+E017

LICENCE
  Commercial use is fine. Do not share or resell the font files themselves. See LICENSE.txt.

Made by R-EqualsMe Studios. Fonts drawn pixel by pixel on a grid and built into TTF, BMFont and Godot files by our
own scripts; Godot 4.7's renders were compared with the source drawings, pixel for pixel.

The full GLYPH:STATE adds Reliquary (12 px text) and Grimoire (24 px blackletter display), with a theme
that merges over any Godot Theme: https://r-equalsme.itch.io/glyphstate
