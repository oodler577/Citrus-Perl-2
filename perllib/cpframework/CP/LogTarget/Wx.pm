#########################################################################################
# Package       CP::LogTarget::Wx
# Description:  Package Description
# Created       Thu Dec 08 07:45:13 2011
# svn id        $Id: Wx.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::LogTarget::Wx;

#########################################################################################

use CP::Perl;
use CP::Constant qw( :log );
use Wx;

require CP::LogTarget::Base;
use base qw( CP::LogTarget::Base );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new('Wx');
    return $self;
}

sub PrintLog {
    my( $self, $level, $message) = @_;
    
    if( $level == CP_LOG_LEVEL_ERROR ) {
        Wx::LogError( $message );
    } elsif( $level == CP_LOG_LEVEL_WARN ) {
        Wx::LogWarning( $message );
    } elsif( $level == CP_LOG_LEVEL_MESSAGE ) {
        Wx::LogMessage( $message );
    } else {
         # do nothing - levels notice, info and debug will be handled by other log targets if they exist
    }
    return;
}

sub LogStatus {
    my $self = shift;
    my @args =  $self->parse_log_params(@_);
    Wx::LogStatus( @args );
}

sub LogFlush {
    my $self = shift;
    #Wx::Log::GetActiveTarget->Flush;
    Wx::Log::FlushActive;
}

1;