#########################################################################################
# Package       CM::Build::Module::Alien_wxWidgets
# Copyright:    Copyright (c) 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::Alien_wxWidgets;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );
use CP;
use File::Copy::Recursive;

sub new {
    my ($class, %params) = @_;
    $params{sourcename} = 'Alien-wxWidgets-0.68';
    $params{builder} = 'mb';
    #$params{patches} = [ 'alien-wxwidgets.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

sub extract_source {
    my $self = shift;
	my $wxversion = $self->wxwidgets;
    $self->SUPER::extract_source( @_ );
    chdir( $self->buildpath );
    my $widgetssuffix = ( $wxversion =~ /^2\.8/ ) ? 'tar.gz' : 'tar.bz2';
    my $sourcename = qq(wxWidgets-${wxversion}.$widgetssuffix);
    my $sourcetar = $self->trunkroot . qq(/libsource/$sourcename);
    if(-f $sourcetar ) {
        File::Copy::copy($sourcetar, $sourcename) or die qq(failed to copy $sourcetar);
    }
}

sub do_buildfile {
    my $self = shift;
	
    chdir( $self->buildpath );
    my $prefix = $self->installprefix;
    
    my $wxversion = $self->wxwidgets;
    my $widgetssuffix = ( $wxversion =~ /^2\.8/ ) ? 'tar.gz' : 'tar.bz2';
    
    my $osxi386flags = join ' ', map { qq{$_='-arch i386'} } qw( CFLAGS CXXFLAGS LDFLAGS OBJCFLAGS OBJCXXFLAGS );
	my $osxi64flags = join ' ', map { qq{$_='-arch x86_64'} } qw( CFLAGS CXXFLAGS LDFLAGS OBJCFLAGS OBJCXXFLAGS );
	my $osxuniversalflags = join ' ', map { qq{$_='-arch i386 -arch ppc'} } qw( CFLAGS CXXFLAGS OBJCFLAGS OBJCXXFLAGS LDFLAGS );
    my $osxSDK;
    my $osxSDKversion;
    my $osxMINver;
    
    if( CP::IsMac() ) {
		( $osxSDKversion, $osxSDK ) = $self->get_max_osk_min_sdk();
         $osxMINver = $self->macosx_version_min;
    }
    
    my $command;
    if( $wxversion =~ /^2\.8/ ) {
        if(CP::IsWindows()) {
            my $extraflags = qq(CPPFLAGS=\\\"-mms-bitfields -fno-strict-aliasing\\\" USE_OPENGL=1 USE_QA=1 VENDOR=citrusperl );
            $command = qq(perl Build.PL --wxWidgets-graphicscontext=1 --wxWidgets-build=1 );
            $command .= qq(--wxWidgets-source=$widgetssuffix --wxWidgets-unicode=1 --wxWidgets-build-opengl=1 );
            $command .= qq(--wxWidgets-mslu=0 --wxWidgets-version=$wxversion );
            $command .= qq(--wxWidgets-extraflags=\"$extraflags\" --prefix $prefix );
        } elsif( CP::IsMac()) {
            if( $self->architecture eq 'u32') {
				# CC=gcc-4.0 CXX=g++-4.0 LD=g++-4.0
				
				my $osxextraflags = qq(CC=gcc-4.0 CXX=g++-4.0 LD=g++-4.0 --enable-universal_binary --enable-graphics_ctx --with-opengl --disable-compat26 --enable-mediactrl --with-expat=builtin --with-libjpeg=builtin --with-libpng=builtin --with-regex=builtin --with-libtiff=builtin --with-zlib=builtin --with-expat=builtin --with-libxpm=builtin --with-macosx-sdk=/Developer/SDKs/MacOSX10.4u.sdk --with-macosx-version-min=$osxMINver);
				$command = qq(perl Build.PL --wxWidgets-extraflags=\"$osxextraflags\" --wxWidgets-build=1 --wxWidgets-source='$widgetssuffix' --wxWidgets-unicode=1 --wxWidgets-build-opengl=1 --wxWidgets-version=$wxversion --prefix $prefix);

            } elsif( $self->architecture eq 'i32') {
                my $extraflags = $osxi386flags . ' ';
                #$extraflags .= '-Wl,-headerpad_max_install_names '; # needs to be in LDFLAGS etc - but as we shove to a huge path anyway .....
                $extraflags .= '--enable-graphics_ctx --with-opengl --disable-compat26 --enable-mediactrl ';
                $extraflags .= '--with-expat=builtin --with-libjpeg=builtin --with-libpng=builtin ';
                $extraflags .= '--with-regex=builtin --with-libtiff=builtin --with-zlib=builtin ';
                $extraflags .= '--with-expat=builtin --with-libxpm=builtin --with-macosx-version-min=1$osxMINver ';
                $extraflags .= qq(--with-macosx-sdk=$osxSDK );
                
                $command = qq(perl Build.PL --wxWidgets-extraflags=\"$extraflags\" --wxWidgets-build=1 );
                $command .= qq(--wxWidgets-source='$widgetssuffix' --wxWidgets-unicode=1 --wxWidgets-build-opengl=1 );
                $command .= qq(--wxWidgets-graphicscontext=1 --wxWidgets-version=$wxversion --prefix $prefix);
            } else {
                die qq(Incompatible macosx architecture);
            }
        } else {
            if( (CM::IsEL3()) ) {
                my $extraflags = '--disable-mediactrl --disable-compat26 --with-libjpeg=builtin --with-libpng=builtin ';
                $extraflags .= '--with-libtiff=builtin --with-expat=builtin --with-libxpm=builtin';
                $command  = qq(perl Build.PL --wxWidgets-extraflags=\"$extraflags\" --wxWidgets-build=1 );
                $command .= qq(--wxWidgets-source='$widgetssuffix' --wxWidgets-unicode=1 --wxWidgets-build-opengl=0 );
                $command .= qq(--wxWidgets-version=$wxversion --prefix $prefix);
            } else {
                my $extraflags = '--with-opengl --enable-graphics_ctx --disable-compat26 --enable-mediactrl ';
                $extraflags .= '--with-expat=builtin --with-libjpeg=builtin --with-libpng=builtin --with-regex=builtin ';
                $extraflags .= '--with-libtiff=builtin --with-zlib=builtin --with-expat=builtin --with-libxpm=builtin';
                $command = qq(perl Build.PL --wxWidgets-extraflags=\"$extraflags\" --wxWidgets-build=1 );
                $command .= qq(--wxWidgets-source='$widgetssuffix' --wxWidgets-unicode=1 --wxWidgets-build-opengl=1 );
                $command .= qq(--wxWidgets-version=$wxversion --wxWidgets-graphicscontext=1 --prefix $prefix );
            }
        }
    } else {
        # Widgets 3.xx
        if(CP::IsWindows()) {
            my $extraflags = qq(CPPFLAGS=\\\"-mms-bitfields -fno-strict-aliasing\\\" USE_OPENGL=1 USE_QA=1 VENDOR=citrusperl );
            $command = qq(perl Build.PL --wxWidgets-build=1 --wxWidgets-extraflags=\"$extraflags\" );
            $command .= qq(--wxWidgets-source=$widgetssuffix --wxWidgets-unicode=1 --wxWidgets-build-opengl=1 );
            $command .= qq(--wxWidgets-graphicscontext=1 --wxWidgets-mslu=0 --wxWidgets-version=$wxversion --prefix $prefix);
        } elsif( CP::IsMac()) {
            if( $self->architecture eq 'i32') {
                my $extraflags = $osxi386flags . ' ';
                #$extraflags .= '-Wl,-headerpad_max_install_names '; # needs to be in LDFLAGS etc - but as we shove to a huge path anyway .....
                $extraflags .= qq(--enable-graphics_ctx --with-opengl );
                $extraflags .= qq(--enable-mediactrl --with-expat=builtin --with-libjpeg=builtin );
                $extraflags .= qq(--with-libpng=builtin --with-regex=builtin --with-libtiff=builtin );
                $extraflags .= qq(--with-zlib=builtin --with-libxpm=builtin );
                $extraflags .= qq(--with-macosx-sdk=$osxSDK  --with-macosx-version-min=$osxMINver );
                $command = qq(perl Build.PL --wxWidgets-graphicscontext=1 --wxWidgets-extraflags=\"$extraflags\" );
                $command .= qq(--wxWidgets-build=1 --wxWidgets-source='$widgetssuffix' --wxWidgets-unicode=1 );
                $command .= qq(--wxWidgets-build-opengl=1 --wxWidgets-version=$wxversion --prefix $prefix );
			} elsif( $self->architecture eq 'i64') {
                ###########################################################
                #
                # MAIN current MacOSX
                #
                ###########################################################
                
                
                # This Just Builds for current Wx and Alien wxWidgets
                
                # now check for flags needed for different xcode versions
                #{
                #    my $xcodestring = qx(xcodebuild -version) || '';
                #    if ($xcodestring =~ /Xcode\s+(\d+)\.(\d+)/ ) {
                #        my $majorxcodever = $1;
                #        my $minorxcodever = $2;
                #        if (( $majorxcodever > 4 ) || ( $majorxcodever == 4 && $minorxcodever > 3 )) {
                #            my $newflags = q( CC=clang CXX=clang++);
                #            $newflags .= q( CFLAGS='-arch x86_64' CXXFLAGS='-arch x86_64 -stdlib=libc++ -std=c++11');
                #            $newflags .= q( LDFLAGS='-arch x86_64 -stdlib=libc++' OBJCXXFLAGS='-arch x86_64 -stdlib=libc++  -std=c++11');
                #            $newflags .= q( OBJCFLAGS='-arch x86_64');
                #            $osxi64flags .= $newflags;
                #        }
                #    }
                #}
                
                # my $extraflags = $osxi64flags . ' ';
                #$extraflags .= '-Wl,-headerpad_max_install_names '; # needs to be in LDFLAGS etc - but as we shove to a huge path anyway .....
                #$extraflags .= qq(--enable-graphics_ctx --with-opengl );
                #$extraflags .= qq(--enable-mediactrl --with-expat=builtin --with-libjpeg=builtin );
                #$extraflags .= qq(--with-libpng=builtin --with-regex=builtin --with-libtiff=builtin );
                #$extraflags .= qq(--with-zlib=builtin --with-libxpm=builtin );
                #$extraflags .= qq(--with-macosx-version-min=$osxMINver );
                $command = qq(perl Build.PL --wxWidgets-graphicscontext=1 );
                $command .= qq(--wxWidgets-build=1 --wxWidgets-source='$widgetssuffix' --wxWidgets-unicode=1 );
                $command .= qq(--wxWidgets-build-opengl=1 --wxWidgets-version=$wxversion --prefix $prefix );
            } else {
                die qq(Incompatible macosx architecture);
            }
        } else {
            if( (CM::IsEL3()) ) {
                die qq(Incompatible linux architecture);
            } else {
                my $extraflags = '--with-opengl --enable-graphics_ctx --disable-compat26 --enable-mediactrl ';
                $extraflags .= '--with-expat=builtin --with-libjpeg=builtin --with-libpng=builtin --with-regex=builtin ';
                $extraflags .= '--with-libtiff=builtin --with-zlib=builtin --with-expat=builtin --with-libxpm=builtin ';
                $extraflags .= '--with-gtkprint --disable-webview --without-libnotify';
                $command = qq(perl Build.PL --wxWidgets-graphicscontext=1 --wxWidgets-extraflags=\"$extraflags\" );
                $command .= qq(--wxWidgets-build=1 --wxWidgets-source='$widgetssuffix' --wxWidgets-unicode=1 );
                $command .= qq(--wxWidgets-build-opengl=1 --wxWidgets-version=$wxversion --prefix $prefix);
            }
        }
    }
    
    {
        local $ENV;
        $ENV{WX_USE_GRAPHICS_CONTEXT} = 1;
        system($command) and die qq(Buildfile failed);
    }

}

sub do_build_install {
    my $self = shift;
    $self->SUPER::do_build_install( @_ );
    return if !CP::IsWindows();
    
    # for windows we need to strip the dlls and remove the libgcc
    # get the install lib - which is not on our
	# @INC path as the  PERL5LIB localised in
	# Citrus::VendorPack::Base->build_package_content
	# will only apply to external processes we execute  -
	# not in this code
	
	my $libdir;
	{
		unshift( @INC, $self->installprefix . '/lib' );
		require Alien::wxWidgets;
		Alien::wxWidgets->load;
		$libdir = Alien::wxWidgets->shared_library_path;
		shift @INC;
	}
	   
    opendir(MYLIBDIR, $libdir);
    my @dllfiles = grep { /\.dll$/i } readdir(MYLIBDIR);
    closedir(MYLIBDIR);
    
    die qq(did not find dll files ) unless scalar @dllfiles;
    
    chdir( $libdir );
    
    for my $dllfile ( @dllfiles ) {
        my $oldmode = (stat($dllfile))[2];
        my $newmode = $oldmode | 0220;
        chmod($newmode, $dllfile);
        if( $dllfile =~ /^(libgcc|libstdc)/i ) {
            print qq(Removing $dllfile\n);
            unlink($dllfile);
        } else {
			# currently gcc built dlls have no useful debug info for
			# wxWidgets ( SJLJ not supported in wxWidgets libraries )
			#if( $self->wxwidgets =~ /^2\.8/ ) {
			#	# only strip 2.8 dlls
			
				print qq(Stripping symbols from $dllfile\n);
				system( qq(strip $dllfile) ) and die qq(failed to strip $dllfile);
				
			#}
			chmod($oldmode, $dllfile);
        }
    }
}

sub get_prereq {
    return ( qw(  Module::Pluggable )  );
}

1;
