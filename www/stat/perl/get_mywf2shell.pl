#========================================================#
# get_mywf2shell | Version: 1.0 - Oct. 2010              #
#========================================================#
# Author: Daniel Jacob (CBiB)                            #
#========================================================#
# Genetate the shell script based on the workflow files: #
# workflow.select : workflow with selected processors    #
#                   list                                 #
# workflow.params : parameters for each selected         #
#                   processors get from interface        #
# workflow.suppl  : unselected processors list           #
#========================================================#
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

use Getopt::Std;
use libdef;
use strict;

my $DEBUG=1;
my %hsep_ext = ( 1=>'tsv', 2=>'csv', 3=>'csv' );
my %hsep_char = ( 1=>"\\t", 2=>',', 3=>';' );

my %options =();
getopts("w:s:d:t:",\%options);
# w : Workflow
die ("\nUsage: perl $0 -w <workflow directory>\n\n") unless defined $options{w};

my $wfdir     = $options{w};
my $wforig    = $wfdir.'/workflow.orig';
my $wfinput   = $wfdir.'/workflow.select';
my $wfparams  = $wfdir.'/workflow.params';
my $wfsuppl   = $wfdir.'/workflow.suppl';
die ("\nError: $wfdir is not a valid workflow directory\n") unless ( -f $wfinput & -f $wforig );
my $wflow=`cat $wforig`; chomp($wflow);

my $conf = new libdef(-conf=>"$PROG_DIR/../../conf/x2bswf.conf", -wflow=>$wflow, -DEBUG=>$DEBUG);
my $MYROOTDIR = $conf->{ROOTDIR};
my $SCRIPTS   = $conf->{SCRIPTS};
my $WFDIR     = $conf->{WFDIR};
my $PROCDIR   = $conf->{PROCDIR};
my $DATADIR   = $conf->{DATADIR};
my $USE_DT    = $conf->{USE_DT};

print STDERR "Workflow id: $wflow\n";
print STDERR "Workflow tmp: $wfdir\n";

# d : Dataset (optional if it concerns the query built)
my $dsinput=defined $options{d} ? $options{d} : 0 ;
my $dsgen = $dsinput!=1000 ? $dsinput : 0;

# s : session id
my $SID = defined $options{s} ? '/'.$options{s} : '';

# separator type
my $sepid=defined $options{t} ? $options{t} : 0 ;
my $sepchar = $hsep_char{$sepid};
my $sepext = $hsep_ext{$sepid};

my $TMPDIR    ="$MYROOTDIR/tmp$SID/bswf";
my $PTMPDIR   = $TMPDIR;

my $STEP=0;

#====================================================#
# Start to build the shell script (on STDOUT)        #
#====================================================#
print STDOUT qq~#!/bin/bash
# (C) INRA UMR BFP 1332 - DJ 2018
# Scripts of statistical analyses
export LANG=C
export NUMBER_OF_PROCESSORS=\$(cat /proc/cpuinfo | grep 'processor' | wc -l | tr -d "\\n")
export OPENBLAS_NUM_THREADS=\$(cat /proc/cpuinfo | grep 'processor' | wc -l | tr -d "\\n")
~;

unless ($dsinput>0 && $dsinput!=1000) {

#====================================================#
# Copy common functions script                       #
#====================================================#
  print STDOUT qq~
  [ ! -d ./p$STEP ] && mkdir ./p$STEP
~;

  print STDOUT qq~
  find ./p*/ -name 'factors*.$sepext' -exec rm -f {} \\;
  find ./p*/ -name 'data*.$sepext' -exec rm -f {} \\;
~;

#====================================================#
# Init step                                          #
# => Generates 2 types of files: data + factors      #
#====================================================#
# Depending on the source (from Uploaded matrix or from X2DBI Query), the R script 'format_dataset.R' 
# was generated while the preparation step and has been put into the p0 directory ( see getlaunch.inc )
# Both fucntions copy_imported_file() and get_Data_from_X2DBI_Query()

  my $initscript  = "format_dataset.R";
  my $SBIN  = $conf->{'RBIN'};

  print STDOUT qq~
  echo "------------------------------------------------------"
  echo "$STEP: Init"
  echo "------------------------------------------------------"
  rm -f ./*.$sepext
  [ -f ./association.dat ] && mv association.dat association.$sepext
  cp $SCRIPTS/functions.R ./p$STEP/
  
  cd ./p$STEP/
  [ -f ../association.$sepext -a ! -f ./association.$sepext ] && cp ../association.$sepext association.$sepext
  [ ! -f ./input.dat ] && cp ../input.dat input.dat
  $SBIN --vanilla ./$initscript
  cd ..
  cp ./input.dat ./dataset_from_db.$sepext
~;

  print STDOUT qq~
  cp ./p$STEP/data$STEP.$sepext $STEP\_dataset.$sepext
  cp ./p$STEP/factors$STEP.$sepext $STEP\_factors.$sepext
  echo OK
  echo
~;
}
else {
  $STEP=$dsinput;
}

#==============================#
# Reading of the workflow file #
#==============================#
my $STEP1=$STEP;
open (FH,"$wfinput") || die "Unable to open workflow file $wfinput.";
while (<FH>){
    chomp;
    next if /^#/;
    next if /^type/;
    next unless /@/;
    my ($myproc_with_pid,$params) = split /@/;
    my ($pid,$myproc) = split /:/,$myproc_with_pid;
    unless ( -f "$PROCDIR/$myproc.def" ) {
       warn "Undefined Processors  $myproc: ignored\n";
       next;
    }
    if ( -f $wfparams ) {
       my $line = `grep "^$myproc_with_pid\@" $wfparams`;
       chomp $line;
       ($myproc_with_pid,$params) = split /@/, $line;
    }
    $STEP=$STEP1; $STEP1=$pid;
    print STDERR "$STEP1: $myproc, DEF PARAMS = $params\n";
    next if ($pid<=$dsinput & $dsinput!=1000);
    &get_output_shell($STEP,$STEP1, $myproc,$params);
    $STEP++;
}
close FH;

print STDOUT "echo\nexit 0\n";

#=========#
# Methods #
#=========#
sub get_output_shell {
    my ($STEP,$STEP1,$myproc,$params) = @_;

    my %usrparams = $conf->parse_users_params($params);
    my $LAUNCH = (! exists $usrparams{'LAUNCH'} || $usrparams{'LAUNCH'}==1) ? 1 : 0;

    my %processor = $conf->parse_processor($myproc);
    return if $usrparams{'SUPPL'} eq 1;
    my $procname = $processor{'name'};
    my $SBIN = $conf->{$processor{'language'}.'BIN'};
    my $SLIBS = $conf->{'RLIBS'};
    my $INC = exists $processor{'include'} ? $processor{'include'} : '' ;
    my $GENDS = exists $processor{'gends'} ? $processor{'gends'} : 0;
    my $RESET = exists $processor{'reset'} ? $processor{'reset'} : 1 ;
       $RESET = 1 if $dsgen>$dsinput;

    my $cmd = qq~
    echo "------------------------------------------------------"
    echo "$STEP1: $myproc"
    echo "------------------------------------------------------"
    [ ! -d ./p$STEP1 ] && mkdir ./p$STEP1
    [ $LAUNCH -eq 1 -a $STEP1 -gt $dsgen -a $RESET -eq 1 ] && rm -f ./p$STEP1/*
    cp $SCRIPTS/functions.R ./p$STEP1/
    cp $SCRIPTS/www/* ./p$STEP1/

    [ -f $SCRIPTS/$INC ] && cp $SCRIPTS/$INC ./p$STEP1/
    [ -f ./p$STEP/data$STEP.$sepext ] && cp ./p$STEP/data$STEP.$sepext ./p$STEP1
    [ -f ./p$STEP/factors$STEP.$sepext ] && cp ./p$STEP/factors$STEP.$sepext ./p$STEP1
    ~;
    my $options="\n";
    my $script='';
    my $cpdataset = 1;

# The current analysis step > to the "selected dataset step" => checks if the LAUNCH option = 1
if ($STEP1>$dsinput || $dsinput==1000) {

    # The LAUNCH option = 1
    if ($LAUNCH==1) {

        if ($processor{'language'} eq 'R') {
           $cmd .= qq~
        echo "
#-------------------------------------------------
# Beginning of code generated automatically
#-------------------------------------------------
.libPaths( c( \\"$SLIBS\\", .libPaths() ) )
rm(list=ls())
old.par <- par(no.readonly = TRUE)
setwd(\\"$PTMPDIR/p$STEP1\\")
z <- file(\\"pid\\", \\"a\\"); writeLines(as.character(Sys.getpid()), z, sep=\\"\n\\"); close(z);
~;
           $cmd .= $USE_DT ? 
qq~suppressMessages(library(data.table))
dataInMat<- fread(\\"data$STEP.$sepext\\", dec=\\".\\",sep=\\"$sepchar\\", verbose=F, showProgress=F, data.table=F )~ : 
qq~dataInMat<- read.table(\\"data$STEP.$sepext\\", dec=\\".\\", sep=\\"$sepchar\\", stringsAsFactors=F, header=T)~;

           $cmd .= qq~
if (file.exists(\\"factors$STEP.$sepext\\")) {
~;
           $cmd .= $USE_DT ? 
qq~    dataInFact<- fread(\\"factors$STEP.$sepext\\", dec=\\".\\",sep=\\"$sepchar\\", verbose=F, showProgress=F, data.table=F )~ : 
qq~    dataInFact<- read.table(\\"factors$STEP.$sepext\\", dec=\\".\\", sep=\\"$sepchar\\", stringsAsFactors=F, header=T)~;

           $cmd .= qq~
}
association<-array()
if (file.exists(\\"association.$sepext\\")) {
~;
           $cmd .= $USE_DT ? 
qq~    association<- fread(\\"association.$sepext\\", dec=\\".\\",sep=\\"$sepchar\\", verbose=F, showProgress=F, data.table=F )~ : 
qq~    association<- read.table(\\"association.$sepext\\", dec=\\".\\", sep=\\"$sepchar\\", stringsAsFactors=F, header=T)~;

           $cmd .= qq~ 
    association <- association[ nchar(association[,2])>0, ]
}
~;
           $cmd .= qq~
dataOutMat <- \\"data$STEP1.$sepext\\"
dataOutFact <- \\"factors$STEP1.$sepext\\"

~ if $GENDS==1;

           $cmd .= qq~

SEPCHAR <- \\"$sepchar\\"
SEPEXT <- \\"$sepext\\"
STEP <- $STEP1
LAUNCH <- 1
GENDS <- $GENDS
USE_DT <- $USE_DT

#====================================================#
# Execute common function scripts                    #
#====================================================#
source(\\"functions.R\\")
~;
           if (exists $processor{'include'} && -f "$SCRIPTS/$INC" ) {
               $cmd .= qq~source(\\"$INC\\")
~;
           }
        }

        #For each parameters included in the processor's definition
        foreach my $param (@{$processor{'order'}}) {
           my $usrkey = "$param";
           print STDERR "UPARAM: $usrkey = ".$usrparams{$usrkey}."\n";
           my $varvalue = exists $usrparams{$usrkey} ? $usrparams{$usrkey} : $processor{$param}{'varvalue'};
           delete $usrparams{$usrkey} if exists $usrparams{$usrkey};
           my $vartype = $processor{$param}{'vartype'};
           my $value = $varvalue;
           if ($processor{'language'} eq 'PERL') {
               if ($vartype eq 'string') { $value = "'$varvalue'"; }
               $options .= ' '.$processor{$param}{'option'}.' '.$value;
           }
           if ($processor{'language'} eq 'R') {
               if ($vartype eq 'string') { $value = "'$varvalue'"; }
               if ($vartype eq 'list') { $value = "c($varvalue)"; }
               $options .= "$param <- $value\n";
           }
        }
        # For all specified parameters in the workflow definition, but not in the processor one
        foreach my $param (keys %usrparams) {
           print STDERR "UPARAM: $param = ".$usrparams{$param}."\n";
           my $value = $usrparams{$param};
           if ($processor{'language'} eq 'R') {
               $options .= "$param <- $value\n";
           }
        }
        if ($processor{'language'} eq 'PERL') {
           $cmd .= "cp $SCRIPTS/$procname.pl ./p$STEP1/$procname.pl\n";
           $cmd .= "cd ./p$STEP1; $SBIN ./$procname.pl -i data$STEP.$sepext -o data$STEP1.$sepext $options\n";
           $cmd .= "cd ..\n";
        }
        if ($processor{'language'} eq 'R') {
           $cmd .= qq~$options

#-------------------------------------------------
# End of code generated automatically 
#-------------------------------------------------
            " > ./p$STEP1/$procname.R

            cat $SCRIPTS/$procname.R >> ./p$STEP1/$procname.R
            cd ./p$STEP1
            [ -f ./ERROR.txt ] && rm -f ./ERROR.txt
            [ -f ../association.$sepext -a ! -f ./association.$sepext ] && cp ../association.$sepext association.$sepext
            cat ./$procname.R | sed -e "s/\$/<br>/" -e "s/^ /\\&nbsp;/" -e "s/^ /\\&nbsp;/" -e "s/^ /\\&nbsp;/" > ./$procname.R.log
            echo "cat('Elapsed time (s)= ',proc.time()[3],' ... ')" >> $procname.R
            $SBIN --vanilla ./$procname.R  2> ./$procname.log
            [ \$? -ne 0 ] && mv ./$procname.log ./ERROR.txt
            #cat ./$procname.R | /usr/local/bin/R --vanilla --silent  | tee $procname.R.log | grep -v -E "^(>|\+)"
            cd ..
            ~;

        }
        # ERROR if the step has failed
        $cmd .=qq~[ -f ./p$STEP1/ERROR.txt ] && echo "ERROR"\necho\n~;
        # Stop the workflow only if the failed step should generate a new dataset for the next.
        $cmd .=qq~[ -f ./p$STEP1/ERROR.txt -a $GENDS -eq 1 ] && exit 1\n~;
        # OK if the step has succeeded
        $cmd .=qq~[ ! -f ./p$STEP1/ERROR.txt ] && echo "OK"\necho\n~;
        # Get the input dataset as output if no dataset was generated.
        $cmd .= qq~[ ! -f ./p$STEP1/data$STEP1.$sepext ] && cp ./p$STEP1/data$STEP.$sepext ./p$STEP1/data$STEP1.$sepext\n\n~;
        $cmd .= qq~[ ! -f ./p$STEP1/factors$STEP1.$sepext ] && cp ./p$STEP1/factors$STEP.$sepext ./p$STEP1/factors$STEP1.$sepext\n\n~;
    }
      # The LAUNCH option = 0
    else {
        $cmd .= qq~echo "NO LAUNCH"\necho\n~;
        # Propagate the dataset through the unlaunched processors
        $cmd .= qq~cp ./p$STEP1/data$STEP.$sepext ./p$STEP1/data$STEP1.$sepext\n\n~;
        $cmd .= qq~cp ./p$STEP1/factors$STEP.$sepext ./p$STEP1/factors$STEP1.$sepext\n\n~;
        $cpdataset=0;
    }

    # Processor generating a new dataset
    if ($GENDS==1) {
        # Creation of dataset export file
        if ($cpdataset) {
        $cmd .= qq~cp ./p$STEP1/data$STEP1.$sepext $STEP1\_$myproc.$sepext\n\n~;
        $cmd .= qq~[ `du -s -b ./p$STEP1/factors$STEP.$sepext | cut -f1` -ne `du -s -b ./p$STEP1/factors$STEP1.$sepext | cut -f1` ] && cp ./p$STEP1/factors$STEP1.$sepext $STEP1\_factors.$sepext\n\n~;
        }
        # Delete old dataset export file
        else {
        $cmd .= qq~if [ -f $STEP1\_$myproc.$sepext ] && [ $dsinput -ne $STEP1 ]; then\n\trm -f $STEP1\_$myproc.$sepext;\n\techo "The old file $STEP1\_$myproc.$sepext was removed.";\nfi\n~;
        }

        # last id of the generated dataset
        $dsgen=$STEP1;

    }
}
# The current analysis step < to the "selected dataset step" => no launch
 else {
    $cmd .= qq~echo "NO LAUNCH"\necho\n~;
}
    print STDOUT "$cmd\n";
}
