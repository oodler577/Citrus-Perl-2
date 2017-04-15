#########################################################################################
# Package       Citrus::Utils::Handler::OSX
# Description:  Handle 'OSX' Commands
# Created       Sun Apr 01 00:15:05 2012
# SVN Id        $Id: OSX.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::Handler::OSX;

#########################################################################################

use CP::Perl;
use CP::Wx::Download;
use CP::Language;
use CP::Wx::Handler;
use Citrus;
use base qw( CP::Wx::Handler );
use CP::Wx::ProgressTask;
use Citrus::Dist::Utils;

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    return $self;
}

sub reset_sdk {
    my $self = shift;
    
    my $utils = Citrus::Dist::Utils->new;
    my $osxsdk  = $utils->get_macosxsdk;
    
    croak(t('Unable to find valid installed SDK')) unless -d $osxsdk;
    
    my $configobj = Citrus::Dist::Config->new;
    my $config = $configobj->get_config;
    my $citrussdk = $config->{OSXSDK};
    
    return $osxsdk if ( $osxsdk eq $citrussdk );
    
    $config->{OSXSDK} = $osxsdk;
    for my $file ( qw( /lib/Config.pm /lib/Config_heavy.pl ) ) {
        my $filepath = Citrus::RootPath() . $file;
        $utils->replace_path($filepath, $citrussdk, $osxsdk);
    }
    
    my $maincpfile = Citrus::RootPath() . '/lib/Citrus.pm';
    my $altcpfile  = Citrus::RootPath() . '/citrus/lib/Citrus.pm';
    
    $configobj->write_config($config, $maincpfile);
    # fix the alt citrus
    chmod(0644, $altcpfile);
    open my $citrusinfh, '<', $maincpfile or croak(t('Could not open %s : %s', $maincpfile, $!));
    open my $citrusoutfh, '>', $altcpfile or croak(t('Could not open %s : %s', $altcpfile, $!));
    while(<$citrusinfh>) {
        chomp;
        my $line = $_;
        if ( $line =~ /^#CITRUSGUARD$/ ) {
            print $citrusoutfh qq(1;\n\n);
            print $citrusoutfh q(__END__) . qq(\n\n);
            last;
        }
        print $citrusoutfh $line . qq(\n);
    }
    close($citrusinfh);
    close($citrusoutfh);
    chmod(0444, $altcpfile);
    
    return $osxsdk;
}

1;
