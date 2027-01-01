package Set_Config;
# $Id: Config.pm,v 1.0
# Copyright (C) 2003 CBIB - DJ 

use strict;
use Carp qw(carp croak);
use File::Basename 'basename';
use Digest::MD5 qw(md5_hex md5_base64);

use Exporter;

use vars qw( $VERSION @ISA @EXPORT );

$VERSION = '1.0';
@ISA    = 'Exporter';
@EXPORT = ();

# Fichier de configuration global.
# 2 types de section : ENV et GLOBAL
# Section ENV : declaration des variables d'environnement
#     (ajoutees au tableau global $_ENV)
#
# Section GLOBAL : declaration des variables globales
#     (accessible comme attribut de l'instance de l'objet $objet->VAR)
# A cela s'ajoute un sous-type de section, les '_OTHERS' :
#  ENV_OTHERS et GLOBAL_OTHERS identiques dans leur interpretation
#  repectivement comme ENV et GLOBAL. Par défaut, ces sections ne sont pas
# prises en compte, sauf en positionnant le flag -other a 1.

my $GLOB_CONFIG_FILE = '/etc/conf/global.conf';

# Creation d'une instance avec initialisation des
# attributs selon le fichier de configuration global
# et eventuellement avec le fichier de configuration
# passes en parametre. 
#
# -conf   => 'file.conf' : fichier de configuration specifique (optionnel) 
#
# -global => 1/0         : option permettant de (ne pas) lire le fichier
#                          de configuration global. Par defaut a 1 
#
# -others => 1/0         : Selectionne (ou non) les sections OTHERS 
#                          Par defaut a 0
#
sub new {
  my $class    = shift;
  my %options  = @_;

  my $conf     = $options{-conf} || 0;
  my $others   = $options{-others} || 0;
  my $global   = defined $options{-global} ? $options{-global} : 1;

  my $self = {
     OTHERS => $others,
     CONF   => $conf,
     GLOBAL => $global,
  }; 
  bless ( $self,ref($class) || $class );
  $self->_read_configuration($GLOB_CONFIG_FILE) if $self->{GLOBAL} && -f $GLOB_CONFIG_FILE;
  $self->_read_configuration($self->{CONF}) if $self->{CONF};
  return $self;
}

# _read_configuration : methode d'instance (interne)
# Lecture du fichier de configuration passe en entree
sub _read_configuration {
  my $self         = shift;
  my $conf_file    = shift;
  my ($section,$others) = ('','');

# Cas ou pas de fichier de configuration
  croak("$conf_file: fichier inexistant") unless -f $conf_file;

# Parse le fichier de configuration ligne par ligne   
  open CONFIG, "<  $conf_file"  || croak "Pb ouverture fichier $conf_file en lecture\n";
  while (<CONFIG>) {
    chomp;

# traite le cas des lignes inutiles
    s/#.*//;
    s/\s+$//;
    s/^\s+//;
    next unless length;

# traite le cas des lignes d'entete de section
    if (/^\[(.*)\]$/) {
       my $entete = $1;
       ($section,$others) = $entete =~ /^(\S+)_(\S+)$/ ? ($1,$2) :
                            $entete =~ /^(\S+)$/ ? ($1,'') : ('',''); 
       next;
    }

# traite le cas ou les sections 'OTHERS' doivent etre exclues (par defaut)
    next unless ! $others || $self->{OTHERS};

# traite le cas des lignes d'affectation selon la section
    my ($var,$valeur) = split (/\s*=\s*/,$_,2);
    SELECT_TYPE: {
         if ($section eq 'ENV') {
            $ENV{$var} = $valeur;
            last SELECT_TYPE;
         }
         if ($section eq 'GLOBAL') {
            $self->{$var} = $valeur;
            last SELECT_TYPE;
         }
     }
  }
  close CONFIG;
}


1;

