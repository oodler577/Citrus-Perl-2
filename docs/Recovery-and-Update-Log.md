# Recovery and update log

## Historical provenance

- SourceForge hosts the upstream Subversion repository at `https://svn.code.sf.net/p/citrusperl/code/`.
- Subversion HEAD is r32. Trunk’s last change is r31. Revision 32 copies trunk to `tags/v5.24.1.30`. Repository revision numbers are distinct from Citrus’s release numbers.
- The five published Perl 5.24.1 binary archives are labeled release 031. The builder supports a `CITRUS_BUILDING_RAW_RELEASE` override. Binary 031’s source correspondence remains open. The Linux x64 archive’s `Citrus.pm` reports release 31.
- The Windows x64 archive was verified at 57,723,861 bytes with SHA-256 `329d5dc67954d45566b2520e397743a49cb13f64e09cc2fea8938c352a3ddf6b`. The Linux x64 archive was verified at 56,586,499 bytes with SHA-256 `7a46129b67425289e6ff94e1d239845334fb20945f900e12f4a985d8ff2bd5c8`.
- The archived download page points to the original SourceForge files. [Tag commit](https://sourceforge.net/p/citrusperl/code/32/) · [Release files](https://sourceforge.net/projects/citrusperl/files/Perl%205.24.1/) · [Release configuration](https://sourceforge.net/p/citrusperl/code/31/tree/trunk/perllib/build/CM/Build/Config.pm) · [Wayback download page](https://web.archive.org/web/20170303203453/http://www.citrusperl.com/download.html)

## Recovered source history

The Subversion repository UUID is `e656bf9f-f55f-420a-b611-6d64351ad0ac`. The complete dump covers r0–r32 and was loaded into a fresh SVN repository and verified. The dump SHA-256 is `f6969d52c669b543558d28a36803e156aef74f3b24294124142ff2a4a804cf68`. The dump retains SVN directory and copy metadata. In Git, `archive/svn-root` retains all 32 revisions with changes, including the initial directory layout and the creation of both tags. The trunk-based `main` branch carries the original source files. Git tags `PRE_VERSION_2001` and `v5.24.1.30` point to the imported SVN tag records.

## Validation record

Recovery records distinguish SVN data, the converted Git history, archive integrity, runtime observations and build results. A verified download establishes exactly which artifact was retrieved. The Windows smoke test should record relocation, `perl -V`, Wx load, demo launch, dependent launcher creation and execution from a distributed tree on a second machine. The tagged-source rebuild should record the compiler, environment, missing inputs and any difference from the released runtime.

## Future modernization entries

For each change, record a date, commit, affected layer, previous and new component versions, the reason for the change, and build or runtime evidence. For modified upstream files, retain original notices and identify what changed and when in the file. Link the exact toolchain and input archives or hashes used for each result. Record results against the same smoke checks used for the historical runtime.

## GitHub import

GitHub’s regular Git blob limit required moving the 233,478,797-byte historical `win32/builder.patch` to Git LFS. The converted history retains both tags and all 32 SVN commits, including their revision metadata. Git IDs affected by that conversion changed. The [commit map](svn-import-commit-map.csv) records the original archival Git IDs and their equivalents on GitHub.
