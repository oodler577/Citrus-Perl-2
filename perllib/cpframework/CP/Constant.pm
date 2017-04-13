#########################################################################################
# Package       CP::Constant
# Description:  CP Constants
# Created       Thu Dec 08 07:59:43 2011
# svn id        $Id: Constant.pm 9 2013-04-02 15:50:28Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Constant;

#########################################################################################

use CP::Perl;
require Exporter;
use base qw( Exporter );

our(@EXPORT, @EXPORT_OK, %EXPORT_TAGS);

$EXPORT_TAGS{all} = \@EXPORT_OK;

our $VERSION = '0.11';

#----------------------------------------------------------------------------------------
# LOG LEVELS
#----------------------------------------------------------------------------------------

use constant {
    CP_LOG_LEVEL_ERROR      => 0,
    CP_LOG_LEVEL_WARN       => 1,
    CP_LOG_LEVEL_MESSAGE    => 2,
    CP_LOG_LEVEL_NOTICE     => 3,
    CP_LOG_LEVEL_INFO       => 4,
    CP_LOG_LEVEL_DEBUG      => 5,
};

# tags
our @LOGLEVELTAGS = qw(
CP_LOG_LEVEL_ERROR
CP_LOG_LEVEL_WARN
CP_LOG_LEVEL_MESSAGE
CP_LOG_LEVEL_NOTICE
CP_LOG_LEVEL_INFO
CP_LOG_LEVEL_DEBUG
);

# add exports
push ( @EXPORT_OK, @LOGLEVELTAGS );
$EXPORT_TAGS{log} = \@LOGLEVELTAGS;
 
#----------------------------------------------------------------------------------------
# APPLICATION
#----------------------------------------------------------------------------------------

use constant {
    CP_APP_UNKNOWN              => 0,
    CP_APP_WX                   => 1,
    CP_APP_CONSOLE              => 2,
    CP_APP_PG                   => 3,
    CP_APP_APACHE               => 4,
    CP_INSTANCE_SINGLE          => 1,
    CP_INSTANCE_MULTIPLE        => 2,
};

use constant CP_WINDOWS => !!( ( $^O eq 'MSWin32' ) or ( $^O eq 'cygwin' ) or ( $^O eq 'msys' ) );
use constant CP_MSYS    => !!( $^O eq 'msys' );
use constant CP_MACOSX  => !!( $^O eq 'darwin' );
use constant CP_UNIX    => !( CP_WINDOWS or CP_MACOSX );

use constant CP_MSW     => CP_WINDOWS;
use constant CP_MAC     => CP_MACOSX;
use constant CP_GTK     => CP_UNIX;

# tags
our @APPLICATIONTAGS = qw(
    CP_APP_UNKNOWN
    CP_APP_WX
    CP_APP_CONSOLE
    CP_APP_PG
    CP_APP_APACHE
    CP_INSTANCE_SINGLE
    CP_INSTANCE_MULTIPLE
    CP_WINDOWS
    CP_MSW
    CP_MACOSX
    CP_MAC
    CP_UNIX
    CP_GTK
    CP_MSYS
);

# add exports
push ( @EXPORT_OK, @APPLICATIONTAGS );
$EXPORT_TAGS{application} = \@APPLICATIONTAGS;

#----------------------------------------------------------------------------------------
# CONSTRUCTOR TYPES
#----------------------------------------------------------------------------------------

use constant {
    CP_CONSTRUCTOR_STANDARD   => 1,
    CP_CONSTRUCTOR_LABELLED   => 2,
    CP_CONSTRUCTOR_VALIDATED  => 4,
    CP_CONSTRUCTOR_CHOICES    => 8,
    CP_CONSTRUCTOR_BITMAP     => 16,
    CP_CONSTRUCTOR_RADIOBOX   => 32,
    CP_CONSTRUCTOR_SELECTPATH => 64,
    CP_CONSTRUCTOR_NUMBERED   => 128,
    CP_CONSTRUCTOR_SPINCTRL   => 256,
    CP_CONSTRUCTOR_ORDERED_ITEMS => 512,
};

# tags
our @CONSTRUCTORTAGS = qw(
    CP_CONSTRUCTOR_STANDARD
    CP_CONSTRUCTOR_LABELLED
    CP_CONSTRUCTOR_VALIDATED
    CP_CONSTRUCTOR_CHOICES
    CP_CONSTRUCTOR_BITMAP
    CP_CONSTRUCTOR_RADIOBOX
    CP_CONSTRUCTOR_SELECTPATH
    CP_CONSTRUCTOR_NUMBERED
    CP_CONSTRUCTOR_SPINCTRL
    CP_CONSTRUCTOR_ORDERED_ITEMS
);

# add exports
push ( @EXPORT_OK, @CONSTRUCTORTAGS );

$EXPORT_TAGS{constructor} = \@CONSTRUCTORTAGS;

#----------------------------------------------------------------------------------------
# GRID CONSTANTS
#----------------------------------------------------------------------------------------

use constant {
    CP_GRID_VALUE_STRING => 'string',
    CP_GRID_VALUE_NUMBER => 'long',
    CP_GRID_VALUE_FLOAT  => 'double',
    CP_GRID_VALUE_CHOICE => 'choice',
    CP_GRID_VALUE_TEXT   => 'string',
    CP_GRID_VALUE_LONG   => 'long',
    CP_GRID_VALUE_DOUBLE => 'double',
    CP_GRID_VALUE_CUSTOM => 'string'
};

# tags
our @GRIDCONSTS = qw(
    CP_GRID_VALUE_STRING
    CP_GRID_VALUE_NUMBER
    CP_GRID_VALUE_FLOAT
    CP_GRID_VALUE_CHOICE
    CP_GRID_VALUE_TEXT
    CP_GRID_VALUE_LONG
    CP_GRID_VALUE_DOUBLE
    CP_GRID_VALUE_CUSTOM
);

# add exports
push ( @EXPORT_OK, @GRIDCONSTS );

$EXPORT_TAGS{grid} = \@GRIDCONSTS;

#----------------------------------------------------------------------------------------
# CONTROL CONSTANTS
#----------------------------------------------------------------------------------------

use constant {
    CP_COLSORT_INSENSITIVE => 1,
    CP_COLSORT_SENSITIVE   => 2,
    CP_COLSORT_NUMERIC     => 3,
};

# tags
our @CONTROLCONSTS = qw(
    CP_COLSORT_INSENSITIVE
    CP_COLSORT_SENSITIVE
    CP_COLSORT_NUMERIC
);

# add exports
push ( @EXPORT_OK, @CONTROLCONSTS );

$EXPORT_TAGS{controls} = \@CONTROLCONSTS;

#----------------------------------------------------------------------------------------
# Database Types
#----------------------------------------------------------------------------------------

use constant {
    CP_DB_TYPE_STANDARD    => 1,
    CP_DB_TYPE_MEMORY      => 2,
    CP_DB_TYPE_AUTO_MEMORY => 3,
};

# tags
our @CPAPPDBTYPTTAGS = qw(
    CP_DB_TYPE_STANDARD
    CP_DB_TYPE_MEMORY
    CP_DB_TYPE_AUTO_MEMORY
);

# add exports
push ( @EXPORT_OK, @CPAPPDBTYPTTAGS );

$EXPORT_TAGS{database} = \@CPAPPDBTYPTTAGS;


#----------------------------------------------------------------------------------------
# citrus wx version
#----------------------------------------------------------------------------------------

use constant {
    CP_WX_VERSION_NONE  => 0,
    CP_WX_VERSION_28    => 1,
    CP_WX_VERSION_29    => 2,
    CP_WX_VERSION_30    => 2,
};

# tags
our @CPWXVERSIONTAGS = qw(
    CP_WX_VERSION_NONE
    CP_WX_VERSION_28
    CP_WX_VERSION_29
    CP_WX_VERSION_30
);

# add exports
push ( @EXPORT_OK, @CPWXVERSIONTAGS );

$EXPORT_TAGS{wxversion} = \@CPWXVERSIONTAGS;

1;
