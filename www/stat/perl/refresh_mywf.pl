#==================================================#
# refesh_mywf.pl | Version: 1.0 - Oct. 2010        #
#==================================================#
# Author: Daniel Jacob (CBiB)                      #
#==================================================#
# Refresh the workflow with additionnal processors #
# from the workflow file definition                #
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
getopts("c:w:d:",\%options);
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

my $wfdeffile="$WFDIR/workflow.def";
die ("\nError: $wflow is not a valid workflow\n") unless -f $wfdeffile;
print STDERR "Workflow id: $wflow\n";
print STDERR "Workflow tmp: $wfdir\n";

# Get the current list of supplementary processors   
`grep 'SUPPL=1' $wfinput | sed -e "s/^[0-9]\\\+://" > $wfdir/workflow.stmp1`;
`grep 'SUPPL=1' $wfsuppl >> $wfdir/workflow.stmp1`;

# Find additionnal processors
`echo -n '' > $wfdir/workflow.stmp2`;
my $cnt=0;
open (FH,"$wfdeffile") || die "Unable to open definition workflow file $wfdeffile.";
while (<FH>){
    chomp;
    next if /^#/;
    next unless /SUPPL=1/;
    next unless /@/;
    my $line=$_;
    my ($myproc,$params) = split /@/,$line;
    unless( system("grep \"^$myproc@\" $wfdir/workflow.stmp1 1>/dev/null 2>/dev/null")==0 ) {
        `echo "$line" >> $wfdir/workflow.stmp2`;
        $cnt++;
    }
}
close FH;

# Put additionnal processors into the supplementary list
`cat $wfdir/workflow.stmp2 >> $wfsuppl` if ($cnt>0);

# Delete temporay files
`rm -f $wfdir/workflow.stmp?`;

