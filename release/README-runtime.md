# Citrus Perl 2 Windows x64 runtime preview

Double-click `perl/bin/citrusutils.exe` to open Citrus Utilities. [Citrus Utilities guide](https://github.com/oodler577/Citrus-Perl-2/blob/modernize/citrus-utilities-gui/docs/Citrus-Utilities-on-Windows.md).

Extract the ZIP to a folder of your choice. From Command Prompt in that folder:

```bat
perl\bin\perl.exe -v
perl\bin\perl.exe test-wx-sqlite.pl
```

The smoke test opens a small Wx window, closes it automatically, and checks an SQLite query. The ZIP includes Perl, wxPerl, wxWidgets, DBI, DBD::SQLite, and the DLLs needed by the built runtime. The launcher templates are inputs for application packaging. The full Citrus Utilities application packaging workflow and desktop acceptance on Windows 10 and 11 remain in development.

The build logs include the exact input sources and SHA-256 pins in `windows-x64.json`. The repository includes the Citrus source, build profiles, and reproduction guide.

[Build from source](https://github.com/oodler577/Citrus-Perl-2/blob/current/docs/Build-Modern-Perl-on-Windows.md)
