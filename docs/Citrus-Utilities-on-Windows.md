# Citrus Utilities on Windows

Extract the Citrus Perl runtime and double-click `perl\bin\citrusutils.exe`. The original Citrus splash and application window open. To skip the splash, pass `--nosplash`.

- **Manage Installation** displays the active Perl, Wx, wxWidgets and runtime location. Use **Verify Runtime** after moving the extracted folder.
- **Create New Distribution** copies the active Perl tree, including locally installed modules, into a new ZIP. Choose a distribution name and an optional PNG splash, and save the ZIP outside the source runtime. Extract the result and run its own Citrus Utilities launcher.
- **Create Dependent Executable** creates an EXE under `perl\bin` for a script already inside the same `perl` tree. Keep modules and resources in the tree and locate resources relative to the script. Uncheck **GUI executable** for a console launcher. Move the complete runtime with the executable when distributing it.

The Windows preview uses the portable runtime layout. Legacy package-catalog and compiler setup workflows belong to the historical distribution. The application's window settings are written under the user's local application data directory. The runtime's binaries and artwork are read from the extracted runtime.

See [the modern Windows build guide](Build-Modern-Perl-on-Windows.md) for the pinned toolchain and `release/Pack-WindowsRuntime.ps1` for the GUI staging and verification step.
