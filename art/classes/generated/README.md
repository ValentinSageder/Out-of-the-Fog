# Class player designs

The runtime uses the `_sheet_clean.png` variants. Every pose is isolated in a 256×256 cell with a shared foot anchor, so neighboring rows cannot leak feet, heads, weapons, or spell fragments into another animation frame.

The nine rows are front/side/back idle, front/side/back walk, and front/side/back attack. Every row contains six frames. The generated Mage source omitted a separate back-walk row; the cleanup tool duplicates its animated back sequence into the standard runtime layout.

Players can select `Classic — original sprites` or `Lore — new class designs` under System → Profile → Player Design. The choice is stored in the save file and restored across scene changes.

Regenerate the normalized atlases with `tools/build_clean_class_sheets.py` using the bundled workspace Python runtime with Pillow.
