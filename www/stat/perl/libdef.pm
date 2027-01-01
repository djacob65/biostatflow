package libdef;
# $Id: libdef.pm,v 1.0
# Copyright (C) 2008 CBIB - DJ 

my $PROG_DIR;
BEGIN
{
        $PROG_DIR = $0;
        $PROG_DIR =~ s/[^\/]+$//;
        if ( $PROG_DIR !~ /^\s*\// )
        {
                $CUR_DIR = `pwd`;
                chomp($CUR_DIR);
                $CUR_DIR =~ s/\/+\s*$//;
                $PROG_DIR =~ s/\.\/*$//;
                $PROG_DIR = "$CUR_DIR/$PROG_DIR";
        }
        $PROG_DIR =~ s/\/+\s*$//;
}
use lib "$PROG_DIR";

use Carp qw(carp croak);
use File::Basename 'basename';
use Set_Config;
use strict;

use Exporter;

use vars qw( $VERSION @ISA @EXPORT );

$VERSION = '1.0';
@ISA    = 'Exporter';
@EXPORT = qw();


sub new {
  my $class    = shift;
  my %options  = @_;

  my $conf_file  = $options{-conf} || 0;
  my $wflow      = $options{-wflow} || '';
  my $conf = new Set_Config(-conf=> $conf_file);
  my $self = {
    MYROOTDIR => $conf->{ROOTDIR},
    SCRIPTS   => $conf->{BSWFLIB}."/$wflow/scripts",
    WFDIR     => $conf->{BSWFLIB}."/$wflow",
    PROCDIR   => $conf->{BSWFLIB}."/$wflow/def",
    DOCDIR    => $conf->{BSWFLIB}."/$wflow/doc",
  };
  foreach my $key (keys %$conf) { $self->{$key} = $conf->{$key}; }

  bless ( $self,ref($class) || $class );
  return $self;
}

sub parse_users_params {
    my $self      = shift;
    my $strparams = shift;
    my %usrparams = ();
    my @list = split /(&|;)/, $strparams;
    foreach my $defline (@list) {
        next unless length($defline);
        next unless $defline =~ /=/;
        my ($param,$value) = split /=/, $defline;
        $usrparams{$param} = $value;
    }

if ($self->{DEBUG}) {
    foreach my $param (keys %usrparams) { print STDERR "\tUPARAM: $param = ".$usrparams{$param}."\n"; }
}
    return %usrparams;
}

sub parse_default_params {
    my $self      = shift;
    my $strparams = shift;
    my %defparams = ();
    my @list = split /;/, $strparams;
    foreach my $defline (@list) {
        next unless length($defline);
        my ($param,$value) = split /=/, $defline;
    $defparams{$param} = $value;
    }

if ($self->{DEBUG}) {
    foreach my $param (keys %defparams) { print STDERR "\tWPARAM: $param = ".$defparams{$param}."\n"; }
}

    return %defparams;
}

sub parse_processor {
    my $self      = shift;
    my $myproc = shift;

    my %processor = ();
    my $procfile = $self->{PROCDIR}."/$myproc.def";
    open (FP,"$procfile") || die "Unable to open DEF file $procfile.";
    my $line;
    do { $line = <FP> } until ($line =~ /=/ && $line !~ /^#/);
    chomp $line;
    my @list = split /;/, $line;
    foreach my $defline (@list) {
        next unless length($defline);
        my ($param,$value) = split /=/, $defline;
        $processor{$param} = $value;
    }
    $processor{'order'} = ();
    while (<FP>) {
        chomp;
        next if /^#/;
        next unless length;
        my @list = split /;/;
        my ($varname) = ($list[0] =~ /^varname=(.+)$/);
        next unless length($varname);
        push @{$processor{'order'}}, $varname;
        shift @list;
        foreach my $defline (@list) {
           next unless length($defline);
           my ($param,$value) = split /=/, $defline;
           $processor{$varname}{$param} = $value;
        }
    }
    close FP;

if ($self->{DEBUG}) {
    foreach my $param (keys %processor) { 
         if ($param eq 'order') {
          print STDERR "\tPPARAM: $param = ".join(',',@{$processor{'order'}})."\n";
          next;
     }
     if (%{$processor{$param}}) {
         print STDERR "\tPPARAM: $param = ".join(',',keys %{$processor{$param}})."\n";
         foreach my $key (keys %{$processor{$param}}) { print STDERR "\t\t$key =".$processor{$param}{$key}."\n"; }
         next;
     }
         print STDERR "\tPPARAM: $param = ".$processor{$param}."\n"; }
}

    return %processor;
}

1;
