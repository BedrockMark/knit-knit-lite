# Knit Knit Lite

A cozy knitting game where the fabric is built from real stitch structure, so the finished 3D product looks and behaves like the hand-knit item it would be in real life.

## Fabric

**Stitch**:
One loop of yarn pulled through a loop of the previous row; the smallest unit of fabric.
_Avoid_: Loop (when meaning a finished stitch), cell, pixel

**Stitch Type**:
The kind of operation that forms a stitch (e.g. knit, purl, k2tog, yarn over), which decides its look and how it changes the stitch count.
_Avoid_: Stitch style, move

**Row**:
One pass of stitches across the work in flat knitting.
_Avoid_: Line

**Round**:
One full circuit of stitches when knitting in the round.
_Avoid_: Row (when the work is circular), lap

**Construction Method**:
How the fabric is built as a whole: flat (back and forth) or in the round, and in which direction (e.g. top-down, bottom-up).
_Avoid_: Knitting method, style

**Technique**:
A named way of combining stitch types to get a fabric effect, such as garter, stockinette, ribbing, cables, lace or colorwork.
_Avoid_: Pattern (when meaning the effect, not the instructions)

**Cast On**:
Creating the first row or round of loops on the needle, which sets the starting stitch count.
_Avoid_: Start, init row

**Stitch Marker**:
A ring on the needle marking a position in the round, such as the start of a round or a decrease section.
_Avoid_: Flag, pin, bookmark

**Deviation**:
A stitch in the fabric whose stitch type differs from what the pattern called for at that position.
_Avoid_: Error, mistake, wrong stitch

**Right Side / Wrong Side**:
The two faces of flat fabric; the chart shows the right side, so wrong-side rows are worked as the opposite physical action.
_Avoid_: Front/back, inside/outside

**Tink**:
Un-knitting the most recent stitch, returning its loop to the left needle.
_Avoid_: Undo, unravel (unravelling many rows at once is frogging)

## Yarn

**Yarn**:
The material a stitch is made of, described by its colour and yarn weight.
_Avoid_: Thread, wool (wool is a fiber)

**Yarn Weight**:
The thickness class of a yarn (e.g. fingering, worsted, bulky); thicker yarn makes larger stitches.
_Avoid_: Thickness, size

**Gauge**:
The physical size of stitches: stitches and rows per 10 cm, determined by yarn weight.
_Avoid_: Tension (as a measurement), density

**Stripe**:
A colour change made at the start of a row or round; the only colour change v1 supports.
_Avoid_: Colorwork (colorwork changes colour mid-row)

## Making things

**Pattern**:
The complete instructions for making a product: construction method, stitch types per row or round, and yarn.
_Avoid_: Recipe, design (as a noun), blueprint

**Product Template**:
A starting point for a pattern (dishcloth, scarf, beanie) that fixes the construction method and supplies an editable starting chart.
_Avoid_: Preset, base pattern, blueprint

**Chart**:
The grid form of a pattern, one cell per stitch, each cell holding a stitch type; the source of truth a player edits.
_Avoid_: Grid, map

**Written Instructions**:
The text form of a pattern ("k2, p2 to end"), always generated from the chart, never edited directly.
_Avoid_: Recipe, text pattern

**Freestyle**:
Knitting in Creation Mode without a pattern, choosing every stitch type freely.
_Avoid_: Free knit, improv

**Project**:
A piece of knitting in progress in Creation Mode, following a pattern or freestyle; becomes a product when bound off.
_Avoid_: WIP, save, session

**Product**:
The finished 3D object produced by knitting a pattern, such as a scarf or hat.
_Avoid_: Item, creation, output

**Gallery**:
The player's collection of finished products, each viewable in 3D.
_Avoid_: Inventory, collection, showcase

## Play

**Design Mode**:
The mode where the player authors or edits a pattern and may skip ahead to preview the resulting product instantly.
_Avoid_: Editor mode, sandbox (Sandbox is a different concept)

**Creation Mode**:
The mode where the player knits a pattern one stitch at a time with no skipping; the slow process is the point.
_Avoid_: Play mode, knit mode, performance mode

**Stitch Palette**:
The list of unlocked stitch types available in Creation Mode, each bound to a keyboard shortcut.
_Avoid_: Toolbar, hotbar, shortcut list

**Lesson**:
A guided step in the progression that teaches a technique and unlocks it for use.
_Avoid_: Level, tutorial, quest

**Sandbox**:
Free play where every unlocked technique can be used to make anything.
_Avoid_: Free mode, creative mode
