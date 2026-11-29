# iOS build

The project includes a runnable **iOS** export preset and touch controls.

1. Open the project with Godot 4.5.
2. Open **Project > Export > iOS**.
3. The Apple Team ID is configured as `2745BWX3ZW`. The bundle identifier is
   currently `com.valiwahlfish.outofthefog`; change it if you later publish the
   game under a different identifier.
4. Export the project. Keep the output name free of spaces.
5. Open the generated `.xcodeproj` in Xcode, choose the signing team and a paired
   iPhone/iPad, then press **Run**.

The game uses landscape orientation. Touch controls provide movement, automatic
sprint at the outside of the stick, attack, dash, class skill, spin attack, and
pause/menu access. Existing Godot buttons and text fields remain touch-capable.

For App Store distribution, replace all placeholder signing information, update
the version/build number, provide the final store icon, and complete Apple's
privacy metadata before archiving in Xcode.
