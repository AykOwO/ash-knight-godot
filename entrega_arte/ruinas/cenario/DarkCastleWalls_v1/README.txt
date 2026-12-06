DARK CASTLE WALLS - pixel art auto-tiles for Unity (working title)
===================================================================

A dark fantasy castle tileset made of rule tiles. Paint with ONE tile and it picks
the right edge, corner, inner corner and end piece by itself.

CONTENTS
--------
Kale Duvari.asset          Intact castle wall (solid, blocks movement)
Kale Duvari Harabe.asset   Ruined wall. Joins seamlessly with the intact wall. A loose end
                           (one that does not connect to another wall) crumbles in steps.
Kale Duvari Yikinti.asset  Collapsed remains. Flat, no collision, characters walk over it.
Kale Zemini.asset          Castle floor, 8 variations, no collision.
KaleDuvari*.png, KaleZemini.png   The sprite sheets (16 pixels per unit, point filter).
Scripts/                   One small helper script (see below).

REQUIREMENTS
------------
- Unity 6 (developed on 6000.6) or any version with the 2D Tilemap Extras package.
- Package "2D Tilemap Extras" (com.unity.2d.tilemap.extras). Install it from Package Manager
  if it is not already in your project. Rule tiles need it.
- Grid cell size 1 x 1. Sprites are 16 pixels per unit.

HOW TO USE
----------
1. Create a Tile Palette (Window > 2D > Tile Palette) and drag the four .asset files into it.
2. Paint the wall tile on the tilemap that has a TilemapCollider2D (so it blocks movement).
3. Paint ruined wall on the same tilemap. Intact and ruined walls connect to each other.
4. Paint the collapsed remains on a SEPARATE tilemap WITHOUT a collider, and draw it
   above the floor and below the walls. Otherwise characters would be blocked by it.
5. Paint the floor tile on the lowest tilemap.

Sorting order that works well: Floor -3, Remains -2, Walls -1.

NOTES
-----
- The walls are drawn with a raised top and a front face, so a wall tile reaches 4 pixels
  above its cell. Remains and floor stay inside their own cell.
- Intact and ruined walls rely on Scripts/KardesKuralKarosu.cs (a RuleTile that treats
  "sibling" tiles as itself). It lives in the KaleDuvari namespace and its own assembly.
- Rule tiles use a random output, so each piece has 3 variations chosen by position.

LICENSE
-------
Use in commercial and non-commercial projects, with no time limit. ATTRIBUTION IS REQUIRED:
credit the author in your project, for example "Castle wall and floor tiles by Ahmet Hakan Gümüş".
See LICENSE.txt for the full terms.
