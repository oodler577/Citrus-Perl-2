#########################################################################################
# Package       Citrus::Utils::Constant
# Description:  Citrus::Utils::Constants
# Created       Sat Mar 31 20:19:38 2012
# SVN Id        $Id: Constant.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::Constant;

#########################################################################################

use CP::Perl;
use Wx;
require Exporter;
use base qw( Exporter );

our(@EXPORT_OK, %EXPORT_TAGS);
$EXPORT_TAGS{all} = \@EXPORT_OK;
$EXPORT_TAGS{everything} = \@EXPORT_OK;

#----------------------------------------------------------------------------------------
# Events
#----------------------------------------------------------------------------------------

use constant {
    CITRUS_EVT_REFRESH_PANELS => Wx::NewEventType(),  
};

# tags
our @CITRUSEVENTS = qw(
    CITRUS_EVT_REFRESH_PANELS
);

# add exports
push ( @EXPORT_OK, @CITRUSEVENTS );

$EXPORT_TAGS{events} = \@CITRUSEVENTS;

1;
