#==================================================#
# add_new_processor | Version: 1.0 - Oct. 2010     #
#==================================================#
# Author: Daniel Jacob (CBiB)                      #
#==================================================#
# Add a new processor to the selected workflow,    #
# in the workflow file definition                  #
#==================================================#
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

use File::Basename;
use Getopt::Std;
use libdef;
use strict;

my $DEBUG=1;

my %options =();
getopts("w:p:",\%options);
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

print STDERR "Workflow id: $wflow\n";
print STDERR "Workflow tmp: $wfdir\n";

my $myproc=$options{p};
print STDERR "Add Proc = $myproc\n";
my $line_proc=`grep -n "^$myproc\@" $wfsuppl | cut -d':' -f1`;
chomp($line_proc);
my $processor_line=`grep "^$myproc\@" $wfsuppl`;
chomp($processor_line);
print STDERR "Proc Line = $processor_line\n";

my $last_procid=`cat $wfinput | tail -1 | cut -d':' -f1`;
chomp($last_procid);
print STDERR "Last ID = $last_procid\n";

$last_procid++;
print STDERR "New Proc Line = $last_procid:$processor_line\n";

`echo "$last_procid:$processor_line" >> $wfinput`;

my $nbproc=`wc -l $wfsuppl | cut -d' ' -f1`;
chomp($nbproc);
print STDERR "(Line/Total) = ($line_proc/$nbproc)\n";

# remove processor line from workflow.suppl
my $nb_last_lines=$nbproc-$line_proc;
$line_proc--;
`head -$line_proc $wfsuppl        > $wfsuppl.tmp`;
`tail -$nb_last_lines $wfsuppl   >> $wfsuppl.tmp` if $nb_last_lines>0;
`rm -f $wfsuppl; mv $wfsuppl.tmp $wfsuppl`;








