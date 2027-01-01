#========================================================#
# get_mywf2html | Version: 1.0 - Oct. 2010               #
#========================================================#
# Author: Daniel Jacob (CBiB)                            #
#========================================================#
# Genetate the html presentation based on the workflow   #
# files:                                                 #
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

my $conf = new libdef(-conf => "$PROG_DIR/../../conf/x2bswf.conf", -wflow => $wflow, -DEBUG => $DEBUG);
my $MYROOTDIR = $conf->{ROOTDIR};
my $SCRIPTS   = $conf->{SCRIPTS};
my $WFDIR     = $conf->{WFDIR};
my $PROCDIR   = $conf->{PROCDIR};
my $DATADIR   = $conf->{DATADIR};
my $DOCDIR    = $conf->{DOCDIR};
my $URLROOT   = $conf->{URLROOT};
my $URLIMG    = "$URLROOT/stat/img";

print STDERR "Workflow id: $wflow\n";
print STDERR "Workflow tmp: $wfdir\n";

my $catfeed = 'cat0feed' ;
my $dsinput = $options{d};
my $STEP=0;
my $STEP1=0;
my $jscript = '';
my $cnt_proc = 0;
my $cnt_gends = 0;
my $gends_runidx = 0;

#==============================#
# Reading of the workflow file #
#==============================#
open (FH,"$wfinput") || die "Unable to open workflow file $wfinput.";
while (<FH>){
    chomp;
    next if /^#/;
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
       ($myproc_with_pid,$params) = split /@/, $line if length($line)>1;
    }
    $STEP=$STEP1; $STEP1=$pid;
    print STDERR "$STEP1: $myproc\n";
       $jscript .= &get_output_html($STEP,$STEP1,$myproc,$params,$dsinput);
    $cnt_proc++;
}
close FH;

# Add an analysis form
print STDOUT qq~
<script type="text/javascript">
numfeeds[0] = $cnt_proc;
get_params_from_processors = function (data, ftest) {
   $jscript
   procStop=0;
   return(data);
}
</script>
~;

if (-f $wfsuppl) {
   open (FH,"$wfsuppl");
   my %category = ();
   while (<FH>){
       chomp;
       next if /^#/;
       next unless /@/;
       my ($myproc,$params) = split /@/;
       unless ( -f "$PROCDIR/$myproc.def" ) {
          warn "Undefined Processors  $myproc: ignored\n";
          next;
       }
       my %processor = $conf->parse_processor($myproc);
       my $cat= exists $processor{'category'} ? $processor{'category'} : 'Others';
       $category{$cat} = '' if ! exists $category{$cat};
       my $proclabel = $processor{'label'};
       my $infobulle=$proclabel;
       if ( -f "$DOCDIR/$myproc.xml" ) {
           $infobulle = &getdesc("$DOCDIR/$myproc.xml");
           $infobulle = $proclabel unless length($infobulle);
       }
       $category{$cat} .= "<option value='$myproc' title='$infobulle' alt='$infobulle'>$proclabel</option>";
    }
    my $options = '';
    foreach my $cat (sort keys %category) {
       $options .= "<optgroup label='".$cat."'>".$category{$cat}."</optgroup>" unless $cat eq 'Others';
    }
    $options .= "<optgroup label='Others'>".$category{'Others'}."</optgroup>" if exists $category{'Others'};
    if (length($options)) {
       print STDOUT qq~
    <!-- Add an analysis -->
    <div style="display:inline;" id="add_analysis">
    <fieldset class="bcolor x2dbi_bg x2dbi_shadow1">
    <p></p>
    <select id="addaname" name="addaname" onchange="get_new_processor('addaname');">
    <option value='' title='Add an analysis' alt='Add an analysis' selected>-- Add an analysis --</option>
    $options
    </select>
    <!--input type="button" name="ADD" value="Add an analysis" onclick="get_new_processor('addaname');"-->
    <p></p>
    </fieldset><br>
    </div>
    ~;
    }
}

print STDOUT qq~
<!-- Launch -->
<div class="x2dbi_shadow1" style="display: inline;" id="launch">
<input type="button" name="RUN" value="Launch Analysis" onclick="launch_processors('$dsinput');">
<p></p>
</div>
~;

sub get_output_html {
    my ($STEP,$STEP1,$myproc,$params,$dsinput) = @_;

    my %defparams = $conf->parse_default_params($params);
    my %processor = $conf->parse_processor($myproc);
    my $procname  = $processor{'name'};
    my $proclabel = $processor{'label'};

    my ($STEPimg, $STEP1_processor) = ($STEP.'img' , $STEP1.'_processor' );
    my ($html,$html_param,$jscript,$jscript_nosel);
    print STDERR "get_output_html: $STEP - $STEP1 $myproc - $procname - $params - $dsinput\n";
    $jscript = "data = data + '&p$STEP1_processor='+document.getElementById('p$STEP1_processor').value;\n";
    $jscript_nosel = "data = data + '&p$STEP1_processor=\"$myproc\"';\n";

    my $LAUNCH = exists $defparams{'LAUNCH'} ? $defparams{'LAUNCH'} : 1 ;       
    my $checked = $LAUNCH ? 'checked' : '';
    my $STEP1_launch = $STEP1.'_LAUNCH';
    my $STEP1_proctitle = $STEP1.'_proctitle';
    my $title_class = $LAUNCH ? 'title' : 'title_red' ;
    $html_param .= qq~&nbsp;&nbsp;<input id="p$STEP1_launch" type="checkbox" name="p$STEP1_launch" value="$LAUNCH" $checked 
                          onchange="check_launch('p$STEP1_launch','p$STEP1_proctitle');">Launch&nbsp;&nbsp;~;
    $jscript .= "data = document.getElementById('p$STEP1_launch').checked ? data + '&p$STEP1_launch=1' : data + '&p$STEP1_launch=0';\n";
    $jscript_nosel .= "data = data + '&p$STEP1_launch=$LAUNCH';\n";

    #For each parameters included in the processor's definition
    my ($blk_id, $blk_master, $blk_selname, $blk_option ) = ( '', '', '', '' );
    my ($blk_select, $blk_tags, $blk_optend, $blk_start, $blk_end) = ( 0, 0, 0, 0, 0 );
    my %blkSelect = ();
    my @blk_selitems = ();
    my $jsSwitch = '';

    foreach my $param (@{$processor{'order'}}) {
        my $varlabel = $processor{$param}{'varlabel'};
        my $varvalue = exists $defparams{$param} ? $defparams{$param} : $processor{$param}{'varvalue'};
        delete $defparams{$param} if exists $defparams{$param};
        my $vartype  = $processor{$param}{'vartype'};
        my $widget   = $processor{$param}{'widget'};
        my $values   = $processor{$param}{'values'};
        my $ftest    = (exists $processor{$param}{'ftest'} && $processor{$param}{'ftest'} ) ? 1 : 0;
        my $STEP1_param = $STEP1.'_'.$param;
        my $html_space = '<br>';

        if ( exists $processor{$param}{'joinprev'} && $processor{$param}{'joinprev'} ) {
           $html_space = '&nbsp;&nbsp;';
           $html_space = "$html_space|" if length($varlabel);
        }

        # Deal the blocks
        $blk_select = exists $processor{$param}{'blockselect'} && $processor{$param}{'blockselect'};
        $blk_tags   = exists $processor{$param}{'blocktags'}   && $processor{$param}{'blocktags'};
        $blk_option = exists $processor{$param}{'blockoption'} && $processor{$param}{'blockoption'};
        $blk_optend = exists $processor{$param}{'blockoptend'} && $processor{$param}{'blockoptend'};
        $blk_start  = exists $processor{$param}{'blockstart'}  && $processor{$param}{'blockstart'};
        $blk_end    = exists $processor{$param}{'blockend'}    && $processor{$param}{'blockend'};

        if ( $blk_start ) {
           $blk_id = "p$STEP1_param".'_blk'.$processor{$param}{'blockstart'};
           $blk_master = "p$STEP1_param"; 
        }

        if ($blk_select) {
           @blk_selitems = ();
           $blk_selname = "p$STEP1_param";
           $jsSwitch=$blk_selname.'_Switch';
           $blkSelect{$blk_select}{Items} = @blk_selitems;
           $blkSelect{$blk_select}{selname} = $blk_selname;
        }

        if (length($blk_option)>0) {
           my $opt_item = $blk_option;
           my ($key, $opt) = split /,/, $blk_option, 2;
           if( length($opt) ) {
              @blk_selitems = ();
              foreach my $item (@{ $blkSelect{$key}{Items} }) { push @blk_selitems, $item; }
              $blk_selname = $blkSelect{$key}{selname};
              $jsSwitch=$blk_selname.'_Switch';
              $opt_item = $opt;
           }
           my $spanid=$blk_selname.'_'.$opt_item;
           $html_param .= qq~<span id="$spanid" style="display: none;">~;
        }

        $html_param .= $html_space;

        # Depending on the Widget
        $html_param .= qq~&nbsp;&nbsp;<u>$varlabel</u>:&nbsp;~ if length($varlabel);
        WIDGET: {
             my $autocomplete = '';
             if (exists $processor{$param}{'autocompletion'}) {
                 my $key_auto=$processor{$param}{'autocompletion'};
                 my $jscall = "initAutoComplete(document.getElementById('p$STEP1_param'),'&key=$key_auto','autocompl');";
                 $autocomplete  = " autocomplete='off' onkeydown=\"$jscall\" ";
             }
             if (lc($widget) eq 'null') {
                 $jscript .= "data = data + '&p$STEP1_param='+";
                 $jscript .= $vartype eq "string" ? "\"$varvalue\"" : "$varvalue";
                 $jscript .= ";\n";
                 last WIDGET;
             }
             if (lc($widget) eq 'text') {
                 $html_param .= qq~<input id="p$STEP1_param" type="text" name="$param" value="$varvalue" size="$values" $autocomplete>~;
                 $jscript .= "if( document.getElementById('p$STEP1_launch').checked && ftest==1 && document.getElementById('p$STEP1_param').value == '' ) { alert('Error: $proclabel - \"$varlabel\" has to defined!'); return false; }\n" if ($ftest);
                 $jscript .= "data = data + '&p$STEP1_param='+document.getElementById('p$STEP1_param').value;\n";
                 last WIDGET;
             }
             if (lc($widget) eq 'radio') {
                 my @list = split /,/,$values;
                 foreach my $item (@list) {
                     my ($itemlabel, $itemval ) = split /:/, $item;
                     my $checked = $itemval eq $varvalue ? 'checked' : '';
                     my $dispval = $itemval==0 ? 'none' : 'inline';
                     my $onclick = ( $blk_start && length($blk_id)>0 ) ? "onclick=\"document.getElementById('$blk_id').style.display='$dispval';\"" : '';
                     $html_param .= qq~<input type="radio" name="p$STEP1_param" value="$itemval" $onclick $checked>$itemlabel&nbsp;&nbsp;~;
                 }
                 $jscript .= "data = data + '&p$STEP1_param='+WhichRadio('p$STEP1_param')\n";
                 last WIDGET;
             }
             if (lc($widget) eq 'checkbox') {
                 my $checked = $varvalue eq 1 ? 'checked="checked"' : 'checked=""';
                 $html_param .= qq~<input type="checkbox" name="p$STEP1_param" value="1" $checked>&nbsp;&nbsp;~;
                 last WIDGET;
             }
             if (lc($widget) eq 'select') {
                 my @list = split /,/,$values;
                 my $onclick = ($blk_select) ? "onclick=\"$jsSwitch();\"" : '' ;
                 $html_param .= qq~<select id="p$STEP1_param" name="p$STEP1_param" $onclick>~;
                 foreach my $item (@list) {
                     my ($itemlabel, $itemval ) = split /:/, $item;
                     my $checked = $itemval eq $varvalue ? 'selected' : '';
                     push @blk_selitems, $itemval if ($blk_select);
                     $html_param .= qq~<option value="$itemval" $checked>$itemlabel</option>~;
                 }
                 $html_param .= qq~</select>~;
                 $jscript .= "data = data + '&p$STEP1_param='+document.getElementById('p$STEP1_param').options[document.getElementById('p$STEP1_param').selectedIndex].value;\n";
                 last WIDGET;
             }
        }
        
        $jscript_nosel .= "data = data + '&p$STEP1_param=\"$varvalue\"'\n";

        if ($blk_select) {
             $html_param .= qq~<script type="text/javascript">var $jsSwitch=function(){ item=document.getElementById('$blk_selname').options[document.getElementById('$blk_selname').selectedIndex].value; var h=new Object(); ~;
             $blkSelect{$blk_select}{Items} = [];
             my @tags = split /,/,$blk_tags if ($blk_tags);
             for(my $idx = 0; $idx <= $#blk_selitems; $idx++) {
                  my $item = $blk_selitems[$idx];
                  push @{ $blkSelect{$blk_select}{Items} }, $item;
                  my $tag = ($blk_tags) ? $tags[$idx] : $item;
                  $html_param .= qq~h['$item']='$tag'; ~;
             }
             $html_param .= qq~for (var key in h) {el=document.getElementById('$blk_selname'+'_'+h[key]); if (el !=null) el.style.display='none';} if (h.hasOwnProperty(item)){ el=document.getElementById('$blk_selname'+'_'+h[item]); if (el !=null) el.style.display='inline'; }}; $jsSwitch();</script>~;
             $blk_end=0;
             $blk_optend=0;
        }
        if ( $blk_optend ) {
             $html_param .= qq~</span>~;
        }
        $blk_select=0;
        $blk_tags=0;
        $blk_option=0;
        $blk_optend=0;

        if ( $blk_start ) {
             $html_param .= qq~<script type="text/javascript">if (WhichRadio('$blk_master')>0) document.getElementById('$blk_id').style.display='inline';</script><span id="$blk_id" style="display: none;">~;
             $blk_end=0;
        }
        if ( $blk_end ) {
             $html_param .= qq~</span>~;
             $blk_id = '';
             $blk_master = '';
        }
        $blk_start=0;
        $blk_end=0;

    }
    $html_param .= qq~</span>~;

    # For all specified parameters in the workflow definition, but not in the processor one
    foreach my $param (keys %defparams) {
        next if $param =~ /(LAUNCH|SUPPL)/;
        my $varvalue = $defparams{$param};
        my $STEP1_param = $STEP1.'_'.$param;
        $jscript .= "data = data + '&p$STEP1_param=$varvalue'\n";
    }

    $html_param .= qq~
    <br></div><br>
    </fieldset>
    </div>
    </div>
    <p></p>
~;

if ($STEP>=$dsinput or $dsinput==1000) {
    my $wimg='wminus.png';
    my $disp='inline';
    unless ($LAUNCH) { $wimg='wplus.png'; $disp='none'; }
    # Help link
    my $helplink = '';
    my $filehelp = "$DOCDIR/$myproc.xml";
    if (-e $filehelp) {
        $helplink  = "<td align='right'><img style='cursor:help;vertical-align:bottom;' src='$URLIMG/help.png' onclick=\"load_helpdiv('$proclabel','$myproc')\">";
        $helplink .= "</td><td width='10px'></td>";
    }
    if ( system("grep \":$myproc\@.*SUPPL=1\" $wfinput >/dev/null") == 0 ) {
        $helplink .= "<td align='right' width='21px'><img src=\"$URLIMG/close3.png\" width=\"15px\" onclick=\"del_suppl_processor('$myproc');\"></td>";
    }
    my $titleclass = $LAUNCH ? "title" : "title_red" ;
    $html = qq~
    <!-- processor p$STEP1 -->
    <div class="hcolor x2dbi_bg x2dbi_shadow1">
    <table width='100%'><tr><td align='left'>
    <strong>
    <img src="$URLIMG/$wimg" onClick="flipDisplay('$catfeed$STEP')" id="$catfeed$STEPimg" class="link">&nbsp;
    <a id="p$STEP1_proctitle" class="$title_class">$proclabel</a>
    </strong>
    </td>
    $helplink
    </tr></table>
    </div>
    <div style="display: $disp" id="$catfeed$STEP">
    <div class="bcolor">
    <fieldset class="x2dbi_bg x2dbi_shadow1 x2dbi_fontext">
    <br><div class="x2dbi_line">
    <input type="hidden" id="p$STEP1_processor" value="$myproc">
    $html_param
~;
}
else {
    $html = qq~
    <!-- processor p$STEP1 -->
    <!--div class="hcolor">
    <strong>
    <img src="$URLIMG/wplus.png" id="$catfeed$STEPimg" class="link">&nbsp;<a id="p$STEP1_proctitle" class="title_red">$proclabel</a>
    </strong>
    </div>
    <p></p-->
    <input type="hidden" id="p$STEP1_processor" value="$myproc">
~;
    $jscript = $jscript_nosel;
}

    print STDOUT $html;
    return $jscript;
}

sub getdesc {
    my $xmlfile = shift;
    open (FD,"$xmlfile");
    my $infos='';
    while (<FD>) {
        chomp;
        s/^\s+//;
        s/\s+$//;
        if (/description/ .. /\/description/) {
           s/<.?description>//g;
           next if /^$/;
           $infos .= "$_ ";
           $infos =~ s/\[([^\|]+)\|http[^\]]+\]/$1/g;
           $infos =~ s/_NL_/\n/g;
        }
    }
    close FD;
    return $infos;
}
