#########################################################################################
# Package       Citrus::Dist::Utils::Constant
# Description:  Citrus Helpers
# Created       Thu Mar 29 13:26:11 2012
# SVN Id        $Id: Constant.pm 73 2012-10-03 02:53:37Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Dist::Utils::Constant;

#########################################################################################

use strict;
use warnings;
require Exporter;
use base qw( Exporter );

our @_export_matchpath = qw(
    CITRUS_MATCHPATH_MISSING
    CITRUS_MATCHPATH_BACK
    CITRUS_MATCHPATH_FORWARD
    CITRUS_MATCHPATH_DOUBLE
    CITRUS_MATCHPATH_DELREBOOT
    CITRUS_MATCHPATH_SYMLINK
    CITRUS_MATCHPATH_TEXT
    CITRUS_MATCHPATH_BINARY
    CITRUS_MATCHPATH_OSXTOOLS
    CITRUS_MATCHPATH_UPDATE
);

our @EXPORT_OK = ( @_export_matchpath );

our %EXPORT_TAGS = (
    matchpath => \@_export_matchpath,
    all       => \@EXPORT_OK,
);

sub CITRUS_MATCHPATH_MISSING   { 0 }
sub CITRUS_MATCHPATH_UPDATE    { 1 }
sub CITRUS_MATCHPATH_FORWARD   { 2 | CITRUS_MATCHPATH_UPDATE }
sub CITRUS_MATCHPATH_BACK      { 4 | CITRUS_MATCHPATH_UPDATE }
sub CITRUS_MATCHPATH_DOUBLE    { 8 | CITRUS_MATCHPATH_UPDATE }
sub CITRUS_MATCHPATH_DELREBOOT { 16 }
sub CITRUS_MATCHPATH_SYMLINK   { 32 }
sub CITRUS_MATCHPATH_TEXT      { 64 }
sub CITRUS_MATCHPATH_BINARY    { 128 }
sub CITRUS_MATCHPATH_OSXTOOLS  { 256 | CITRUS_MATCHPATH_UPDATE }

1;
