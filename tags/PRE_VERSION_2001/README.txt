The majority of code used to build Citrus Perl is contained within the
Citrus Perl distribution itself. However, there are certain external
dependencies that need to be prebuilt first (such as libpq, libgd etc.)
Whilst it would not be usual to include the build process for common
external dependencies these may be included within Citrus in the future.

For now, the location and platform dependent scripts / notes used to
build these dependencies are included here.

The code repository currently contains the following folders

------------
libscripts
------------

These scripts contain the configuration parameters and patches used
to build static dependent libraries ( libpq, libgd, libssl etc ) used 
by the Perl modules on different platforms.

The module in the scripts seen as

CM::Build->new( config );

Simply provides the locations of sources and target paths on the current
machine. It should be clear from the code in the scripts what each call 
should return. Simply replacing the returned params with hard coded
paths and architecture should make the scripts fully operable anywhere.

The scripts are provided as a 'note' of how the external dependencies
were built. You may always simply consult the documentation of each
dependency which should describe in full how to build it.

------------
perlconfig
------------

These scripts are used to configure Perl on Linux and Mac OS X. The 
imported varables are explained within the config files themselves.

------------
perlpatch
------------

These are the patches applied to Perl.

They have 3 main purposes.

1. Make the 'vendor' @INC path behave like 'site' (e.g. correctly) on 
   Windows.

2. Provided susbstitution params within Makefiles for Windows ( the parts
   normally manualy edited when building Perl on Windows ).

3. Avoid failing tests on Windows. Note: the tests are not ignored. Before
   removing a test, the tests are run against an installed Perl to ensure
   that the problem is just a build environment issue. 
   
------------
execsrc
------------

Source code for the dependent executables in Citrus

