#########################################################################################
# Package       Citrus::Utils::Console::App
# Description:  Citrus Utils Console App Module
# Created       Fri Mar 30 14:14:38 2012
# SVN Id        $Id: App.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::Console::App;

#########################################################################################

use CP::Perl;
use CP;
use Citrus;
use CP::Application::Console;
use base qw( CP::Application::Console );
use CP::Language;
use Citrus::Dist::Relocate;

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    return $self;
}


sub MainLoop {
    my $self = shift;
    if( Citrus::Relocated() ) {
        CP::LogError(t('This installation of Perl has already been relocated.'));
        exit(1);
    }
    my $error;
    try {
        my $installer = Citrus::Dist::Relocate->new;
        $installer->install_perl;
    } catch {
        $error = $_;
    };
    if($error) {
        CP::LogFormatErrors($error, t('The installation failed'));
    } else {
        CP::LogInfo(t('Installation completed'));
    }
}

1;
