#########################################################################################
# Package       Citrus::Dist::Config
# Description:  Citrus Configuration
# Created       Mon Apr 02 10:33:38 2012
# SVN Id        $Id: Config.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Dist::Config;

#########################################################################################

use CP::Perl;

our $VERSION = '0.02';

sub new {
    my $class = shift;
    my $self = bless {}, $class;
    return $self;
}

our @_confignames = qw(
    Version PerlVersion Release
    Flavour CreatePath DistName BuildPath
    RootPath GCCVersion Architecture
    Signature OSXMinVersion OSXSDK Relocated
    CitrusOS GCCRelease Compatibility
    DistLongName
);

sub get_config_names { @_confignames }

# used when creating and relocating distribution
sub get_config {
    my %config = map { $_ => Citrus->$_() } @_confignames;        
    return \%config;
}

# used when creating and relocating distributions
# call this and break your Perl
sub write_config {
    my( $self, $config, $configfile, $templatefile ) = @_;
    $configfile   ||= $config->{RootPath} . q(/lib/Citrus.pm);
    $templatefile ||= $config->{RootPath} . q(/vendor/lib/auto/share/dist/Citrus/template/Citrus.pm);
    
    my $headpath = $config->{RootPath};
    my $splitpoint = int( length($headpath) / 2);
    my $headpath_a = substr($headpath, 0, $splitpoint);
    my $headpath_b = substr($headpath, $splitpoint);
    
    my $createpath = $config->{CreatePath};
    $splitpoint = int( length($createpath) / 2);
    my $createpath_a = substr($createpath, 0, $splitpoint);
    my $createpath_b = substr($createpath, $splitpoint);
    
    my $buildpath = $config->{BuildPath};
    $splitpoint = int( length($buildpath) / 2);
    my $buildpath_a = substr($buildpath, 0, $splitpoint);
    my $buildpath_b = substr($buildpath, $splitpoint);
    
    my $content = $self->_readfile( $templatefile );
    
    $content =~ s/CITRUS_BUILD_REPLACE_HEADPATH_A/$headpath_a/g;
    $content =~ s/CITRUS_BUILD_REPLACE_HEADPATH_B/$headpath_b/g;
    $content =~ s/CITRUS_BUILD_REPLACE_CREATEPATH_A/$createpath_a/g;
    $content =~ s/CITRUS_BUILD_REPLACE_CREATEPATH_B/$createpath_b/g;
    $content =~ s/CITRUS_BUILD_REPLACE_BUILDPATH_A/$buildpath_a/g;
    $content =~ s/CITRUS_BUILD_REPLACE_BUILDPATH_B/$buildpath_b/g;
    
    for my $configval ( @_confignames ) {
        my $replstring = 'CITRUS_BUILD_REPLACE_CITRUS_' . uc($configval);
        $content =~ s/$replstring/$config->{$configval}/g;
    }
    
    unlink( $configfile ) if -e $configfile;
    die qq(Could not remove existing file $configfile) if -e $configfile;
    $self->_writefile($configfile, $content);
}

sub _readfile {
    my($self, $filepath) = @_;
    my $buffer = '';
    {
        local $@;
        eval {
            open my $fh, '<', $filepath or die qq(Error reading file $filepath : $!);
            $buffer .= $_ while(<$fh>);
            close($fh);
        };
        die $@ if $@;
    }
    return $buffer
}

sub _writefile {
    my($self, $filepath, $content) = @_;
    {
        local $@;
        eval {
            #my $restoremode = ( -f $filepath ) ? (stat($filepath))[2] : 0444;
            #my $writemode = $restoremode | 0220;
            my $restoremode = 0444;
            my $writemode   = 0664;
            chmod($writemode, $filepath) if -f $filepath;
            open my $fh, '>', $filepath or die qq(Error writing file $filepath : $!);
            print $fh $content;
            close($fh);
            chmod( $restoremode, $filepath);
        };
        die $@ if $@;
    }
    1;
}

1;
