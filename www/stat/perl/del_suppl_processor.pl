#==================================================#
# del_suppl_processor | Version: 1.0 - Oct. 2010   #
#==================================================#
# Author: Daniel Jacob (CBiB)                      #
#==================================================#
# Del a suppl processor to the selected workflow,  #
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
print STDERR "Del Proc = $myproc\n";

my $line_proc=`grep -n ":$myproc\@" $wfinput | cut -d':' -f1`;
chomp($line_proc);
my $procid=`grep -n ":$myproc\@" $wfinput | cut -d':' -f2`;
chomp($procid);
my $nbproc=`wc -l $wfinput | cut -d' ' -f1`;
chomp($nbproc);
print STDERR "Proc ID = (Line/Total)  = $procid ($line_proc/$nbproc)\n";

# delete processor directory
`[ -d $wfdir/p$procid ] && rm -rf $wfdir/p$procid`;

# Extract the line which corresponds to the PROC and Add it at the end of workflow.suppl
`cat $wfinput | cut -d':' -f1 --complement | grep "^$myproc\@" >> $wfsuppl`;
`cat $wfsuppl | sort | uniq > $wfsuppl.tmp`;
`rm -f $wfsuppl; mv $wfsuppl.tmp $wfsuppl`;

# remove processor line from workflow
my $nb_last_lines=$nbproc-$line_proc;
$line_proc--;
`head -$line_proc $wfinput        > $wfinput.tmp`;
`tail -$nb_last_lines $wfinput   >> $wfinput.tmp` if $nb_last_lines>0;
`rm -f $wfinput; mv $wfinput.tmp $wfinput`;

