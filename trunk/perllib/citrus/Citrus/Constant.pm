#########################################################################################
# Package       Citrus::Constant
# Description:  Citrus::Constants
# Created       Sat Mar 31 20:19:38 2012
# SVN Id        $Id: Constant.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Constant;

#########################################################################################

use CP::Perl;
require Exporter;
use base qw( Exporter );

our(@EXPORT_OK, %EXPORT_TAGS);
$EXPORT_TAGS{all} = \@EXPORT_OK;
$EXPORT_TAGS{everything} = \@EXPORT_OK;

#----------------------------------------------------------------------------------------
# Citrus App
#----------------------------------------------------------------------------------------

use constant {
    CITRUS_APP_CONSOLE          =>  1,
    CITRUS_APP_GUI              =>  2,
    CITRUS_APP_NOSITECUSTOMIZE  =>  4,
    CITRUS_APP_CLEARENVIRONMENT =>  8,
    CITRUS_APP_ALLOWPERLARGS    => 16,
};

# tags
our @CITRUSAPPCONSTS = qw(
    CITRUS_APP_CONSOLE
    CITRUS_APP_GUI
    CITRUS_APP_NOSITECUSTOMIZE
    CITRUS_APP_CLEARENVIRONMENT
    CITRUS_APP_ALLOWPERLARGS
);

# add exports
push ( @EXPORT_OK, @CITRUSAPPCONSTS );

$EXPORT_TAGS{citrusexec} = \@CITRUSAPPCONSTS;


1;
