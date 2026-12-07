# Use the original release

These instructions describe release 031 and the bundled help. Windows execution is pending a Windows test host. Use a disposable test machine for the 2017 runtime. For Windows x64, download `citrusperl-standard-52401-msw-x64-031.7z` and compare the SHA-256 before extraction. The published digest is `329d5dc67954d45566b2520e397743a49cb13f64e09cc2fea8938c352a3ddf6b`. [Windows download](https://sourceforge.net/projects/citrusperl/files/Perl%205.24.1/citrusperl-standard-52401-msw-x64-031.7z/download)

## Windows

1. Extract the archive into a writable location without spaces, such as `C:\Citrus031`. The archive supplies the `perl` subdirectory. Rename that subdirectory before running a Citrus executable, if desired.
2. From Command Prompt, run the relocation executable. Then use `citrusterm.bat` to open Citrus’s own shell.

   ```bat
   cd /d C:\Citrus031\perl
   bin\relocateperl.exe
   bin\citrusterm.bat
   ```

3. In the Citrus shell, verify that the interpreter is the one you just extracted and that Wx loads. If the bundled `wxperl_demo.pl` is present, launch it from this shell.

   ```bat
   where perl
   perl -V
   perl -MWx -e "print qq(Wx $Wx::VERSION\n)"
   where wxperl_demo.pl
   perl -S wxperl_demo.pl
   ```

4. Open `bin\citrusutils.exe` from the installation tree when you need the GUI. Historical Windows instructions describe **Set GCC** in Citrus Utilities for configuring the matching compiler. Confirm the architecture and compiler visible in the Citrus shell before building XS modules. [Upstream installation help](https://svn.code.sf.net/p/citrusperl/code/trunk/perllib/citrus/auto/share/dist/Citrus/app/res/help/en/installingcitrusperl.htm) · [Windows compiler archives](https://sourceforge.net/projects/citrusperl/files/mingw_for_perl/)

## Linux and Intel Mac

On Linux, extract the release tarball. On Intel Mac, open the release DMG and copy its Perl tree to a writable directory. Choose the destination before starting any launcher, then follow the Unix environment setup from the original help.

```sh
cd /path/to/perl
./bin/relocateperl
. ./bin/citrusvars.sh
command -v perl
perl -V
perl -MWx -e 'print "Wx $Wx::VERSION\n"'
```

Linux’s historical README omits Wx::WebView and notes that some demo components depend on system runtime libraries. The old help’s package names describe systems of the time. Check the loader and the matching system library when a demo fails to start. The Mac build is Intel x64. [Release README](https://sourceforge.net/projects/citrusperl/files/Perl%205.24.1/) · [Installation help](https://svn.code.sf.net/p/citrusperl/code/trunk/perllib/citrus/auto/share/dist/Citrus/app/res/help/en/installingcitrusperl.htm)

## Ship a wxPerl application with its runtime

1. Verify the Perl script under the relocated Citrus interpreter. Put modules and resources inside the runtime tree. The upstream documentation suggests `site/lib/auto/share/dist/APP` for resources and `Citrus::RootPath()` for resolving their location.
2. In Citrus Utilities, open **Create Executable**. Supply the application name, executable name and source script. Choose **GUI Executable** on Windows to hide the console. The default destination is `apps` and the script copy appears in `apps/scripts/NAME.xpl`. Try that launcher before creating the archive.
3. In **Create Distribution**, give the derivative a distinct name and release number. An optional custom installation script runs after relocation. Use `distribution/` under the Perl tree to find the resulting archive.
4. On another machine, extract the entire archive to its final path, relocate it and launch the application. Check that its resources and any saved data work there. If moving an individual Windows launcher on the same machine, keep the corresponding script and contents of `CPerlDepExec` beside it at the documented relative paths.

[Create Executable help](https://svn.code.sf.net/p/citrusperl/code/trunk/perllib/citrus/auto/share/dist/Citrus/app/res/help/en/createexecutable.htm) · [Create Distribution help](https://svn.code.sf.net/p/citrusperl/code/trunk/perllib/citrus/auto/share/dist/Citrus/app/res/help/en/createdistribution.htm)
