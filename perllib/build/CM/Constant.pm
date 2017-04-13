#########################################################################################
# Package       CM::Constant
# Description:  Constants
# Created       Fri Jul 15 16:36:36 2011
# SVN Id        $Id: Constant.pm 2 2012-07-11 12:43:28Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Constant;

#########################################################################################

use strict;
use warnings;
require Exporter;
use base qw( Exporter );

our(@EXPORT, @EXPORT_OK, %EXPORT_TAGS);
$EXPORT_TAGS{all} = \@EXPORT_OK;
$EXPORT_TAGS{everything} = \@EXPORT_OK;

#----------------------------------------------------------------------------------------
# Terminals
#----------------------------------------------------------------------------------------

sub CM_TERMINAL_LINUX_NONE     () { 1 }
sub CM_TERMINAL_LINUX_GNOME    () { 2 }
sub CM_TERMINAL_LINUX_KONSOLE  () { 3 }

# tags
our @CM_TERMINALTAGS = qw(
CM_TERMINAL_LINUX_NONE
CM_TERMINAL_LINUX_GNOME
CM_TERMINAL_LINUX_KONSOLE
);

# add exports
push ( @EXPORT_OK, @CM_TERMINALTAGS );

$EXPORT_TAGS{terminal} = \@CM_TERMINALTAGS;

1;
