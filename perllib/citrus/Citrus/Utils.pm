#########################################################################################
# Package       Citrus::Utils
# Description:  Citrus Perl Utils
# Created       Thu Mar 29 17:00:28 2012
# SVN Id        $Id: Utils.pm 184 2013-04-03 03:03:45Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils;

#########################################################################################
use Citrus;
use CP::Perl;
use CP::Constant qw( :application :log );
use CP::Application (
    appname             => Citrus::DistLongName() . ' Utilities',
    appshortname        => lc(Citrus::DistName()),
    appguid             => '1BAA46D6-2FF1-45A6-87AE-5AA7429C80D3',
    prodguid            => 'B90B35EB-6DEE-4636-822C-3EA18A8BDA63',
    vendorname          => Citrus::DistLongName() . ' Vendor',
    vendorshortname     => lc(Citrus::DistName()) . 'vend',
    productname         => Citrus::DistLongName() . ' Utilities',
    productshortname    => lc(Citrus::DistName()) . 'product',
    version             => '1.0.0.1',
    comments            => 'Utilites for ' . Citrus::DistLongName(),
    trademarks          => '',
    copyright           => 'Copyright (c) 2012-2017 Mark Dootson',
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
    configurewinconsole => Citrus->can('IsPortableRuntime') ? 0 : 1,
    guilogterminal      => 1,
    helpfile            => 'citrusutilities.hhp',
);

sub run { CP::Application->Run() };

1;
