#########################################################################################
# Description:  Script Description
# Created       Sat Oct 06 20:00:41 2012
# svn id        $Id: citrusdevappenv.pl 179 2013-04-03 00:54:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Application::Config::Custom; 
use CP::Perl;
use CP::Constant qw( :application :log );

our %config = (
    appname             => Citrus::DistLongName() . ' Utilities',
    appshortname        => lc(Citrus::DistName()) . '-dev',
    appguid             => '1BAA46D6-2FF1-45A6-87AE-5AA7429C80D4',
    prodguid            => 'C48E9104-8FA8-4856-91F0-5579794A72E6',
    vendorname          => Citrus::DistLongName() . ' Vendor',
    vendorshortname     => lc(Citrus::DistName()) . 'vend-dev',
    productname         => Citrus::DistLongName() . ' Utilities',
    productshortname    => lc(Citrus::DistName()) . 'product-dev',
    version             => '1.0.0.0',
    comments            => 'Utilites for ' . Citrus::DistLongName(),
    trademarks          => '',
    copyright           => 'Copyright (c) 2012 Mark Dootson',
    requireadmin        => 0,
    apptype             => CP_APP_WX,
    instance            => CP_INSTANCE_MULTIPLE,
    loglevel            => CP_LOG_LEVEL_NOTICE,
    supporturl          => 'http://www.citrusperl.com',
    optionstrict        => 1,
    optionextra         => { nosplash => 'nosplash' },
    appclass            => 'Citrus::Utils::App',
    usethreads          => 1,
    localresourcepath   => 'SEARCHINC/auto/share/dist/Citrus/app/res',
    locallibpath        => undef,
    guilogterminal      => 1,
    helpfile            => 'citrusutilities.hhp',
    
);

1;
