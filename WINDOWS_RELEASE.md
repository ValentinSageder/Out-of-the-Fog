# Windows release

Create a clean Windows release package from the project root:

```sh
./tools/build_windows_release.sh
```

The distributable archive is written to `dist/The-next-BIG-thing-windows-x86_64.zip`.
It contains only the release executable, its Godot resource pack, a short readme,
and SHA-256 checksums. Do not distribute the `.console.exe` debug wrapper or an
archive created with Godot's **Export PCK/ZIP** button.

## Microsoft Defender / SmartScreen

The clean package reduces avoidable antivirus heuristics, but an unsigned new
executable can still show the reputation warning "Windows protected your PC".
That warning is not the same as a named malware detection.

For public releases, sign every executable with the same trusted Authenticode
code-signing identity. In Godot, configure the sign tool under
**Editor Settings > Export > Windows**, then enable **Codesign** in the Windows
export preset and select the certificate identity. Never commit a certificate or
its password to this repository.

If Defender reports a specific threat name instead of only an unknown publisher,
submit the exact release archive to Microsoft Security Intelligence as a software
developer and wait for analysis before distributing it.
