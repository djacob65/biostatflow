<?php

# Populate some variables
$BSWFLIB = $conf->BSWFDIR;

include ('libworkflow.inc');
include ('getwfdsid.inc');

$WF_mypath      = isset($_POST['WF_mypath'])  ? $_POST['WF_mypath']  : 0;
$WF_mydef       = isset($_POST['WF_mydef'])   ? $_POST['WF_mydef']   : 0;
$WF_myds        = isset($_POST['WF_myds'])    ? $_POST['WF_myds']    : '';
$WF_save        = isset($_POST['WF_save'])    ? $_POST['WF_save']    : 0;
$WF_reset       = isset($_POST['WF_reset'])   ? $_POST['WF_reset']   : 0;
$WF_newproc     = isset($_POST['WF_newproc']) ? $_POST['WF_newproc'] : 0;
$WF_delproc     = isset($_POST['WF_delproc']) ? $_POST['WF_delproc'] : 0;
$WF_reload      = isset($_GET['WF_reload'])   ? $_GET['WF_reload']   : 0 ;

$is_prev_run=file_exists("$bswfdir/input.dat") or (file_exists("$bswfdir/0_factors.csv") && file_exists("$bswfdir/0_dataset.csv"));

do {

   if ($WF_reload==1 && ! $is_prev_run ) {
       echo '0';
       break;
   }

   # Reset all analyses
   if ($WF_reset==1) {
       $conf->print_log("mywf: RESET=1",$conf->tmpdir);
       $conf->System_cmd("rm -rf $bswfdir/*");
   
       # Copy the workflow from the workflows library to the tmp directory, in order to add processors.
       $wfpath="$BSWFLIB/$WF_mydef/workflow.def";
       if (is_readable($wfpath)) {
          `cp $wfpath $bswfdir/workflow.orig`;
          init_workflow($bswfdir);
          `echo "$WF_mydef" > $bswfdir/workflow.orig`;
       }
   }
   
   #--------------------------------------------#
   
   # Get Parameters from file at the reload step
   if ($WF_reload==1) {
       $CMD="perl ".$conf->perldir."/refresh_mywf.pl -w $bswfdir";
       if ($conf->DEBUG) $conf->print_log("REFRES Workflow: $CMD",$tmpdir);
       $status = $conf->System_cmd("$CMD 1>$bswfdir/wfhtml_add.log","$bswfdir/wfhtml_add.log");
   }
   # Otherwise, get Parameters from interface
   else {
       write_workflow ($bswfdir);
   }
   
   # Add a new processor to the workflow
   if ($WF_newproc) {
       $CMD="perl ".$conf->perldir."/add_new_processor.pl -w $bswfdir -p $WF_newproc";
       if ($conf->DEBUG) $conf->print_log("ADD PROC: $CMD",$tmpdir);
       $status = $conf->System_cmd("$CMD 1>$bswfdir/wfhtml_add.log","$bswfdir/wfhtml_add.log");
       `cat $bswfdir/workflow.select >> $bswfdir/wfhtml_add.log;echo \$?`;
   }
   
   # Del a suppl processor to the workflow
   if ($WF_delproc) {
       $CMD="perl ".$conf->perldir."/del_suppl_processor.pl -w $bswfdir -p $WF_delproc";
       if ($conf->DEBUG) $conf->print_log("DEL PROC: $CMD",$tmpdir);
       $status = $conf->System_cmd("$CMD 1>$bswfdir/wfhtml_del.log","$bswfdir/wfhtml_del.log");
       `cat $bswfdir/workflow.select >> $bswfdir/wfhtml_del.log;echo \$?`;
   }
   
   # Display all the workflow ($WF_myds not defined) OR workflow from the selected dataset step ($WF_myds defined)
   if ($WF_myds=='')
       $WF_myds=$wfdsname;
   
   $CMD="perl ".$conf->perldir."/get_mywf2html.pl -w $bswfdir -d $WF_myds";
   if ($conf->DEBUG) $conf->print_log("WF2HTML: $CMD",$tmpdir);
   $status = $conf->System_cmd("$CMD 1>$bswfdir/wfhtml.html","$bswfdir/wfhtml.log");
   if ($status == 0) {
       `echo "SID=" . $conf->sid . ", func=$func, OK" >> $tmpdir/debug`;
       echo '<BR>'.`cat $bswfdir/wfhtml.html`;
   #    `rm -f $bswfdir/wfhtml.log`;
   #    `rm -f $bswfdir/wfhtml_add.log`;
   #    `rm -f $bswfdir/wfhtml_del.log`;
   }
   else {
        echo <<<EOT
   <fieldset class=BDIV4 x2dbi_bg><legend>ERROR</legend><div>
   <img src="$urlroot/images/img_00.gif" width=800 height=2><br><div id="outputdiv" style="text-align: left;">
EOT;
       echo "<pre>".$conf->print_out($bswfdir/wfhtml.log)."</pre>";
       echo "<div></fieldset>";
       include('errorpopup.inc');
       exit;
   }

} while (0);

?>
