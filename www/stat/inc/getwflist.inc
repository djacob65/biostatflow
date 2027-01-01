<?php

# Populate some variables
$BSWFLIB = $conf->BSWFDIR;

$separator_char = $conf->separator_list[$conf->separator];
$separator_ext = $conf->separator_ext[$conf->separator];

$post_wfname    = isset($_POST['wfname'])  ? $_POST['wfname']   : 0;
$wfname         = isset($_GET['wfname'])   ? $_GET['wfname']    : $post_wfname;

$post_wfdsname  = isset($_POST['wfdsname'])? $_POST['wfdsname'] : 0;
$wfdsname       = isset($_GET['wfdsname']) ? $_GET['wfdsname']  : $post_wfdsname;

$post_resetds   = isset($_POST['resetds']) ? $_POST['resetds']  : 0;
$resetds        = isset($_GET['resetds'])  ? $_GET['resetds']   : $post_resetds;

# Previous run ?
$is_prev_run = file_exists("$bswfdir/input.dat") or 
              (file_exists("$bswfdir/0_factors.csv") && file_exists("$bswfdir/0_dataset.csv")) or 
			  (file_exists("$bswfdir/0_factors.tsv") && file_exists("$bswfdir/0_dataset.tsv"));
$is_prev_run = file_exists("$bswfdir/workflow.orig") ? $is_prev_run : 0;

if (! $is_prev_run ) $resetds=1;

# New workflow selected => hide the dataset selection in the workflow tab
if ($resetds==1) {
    $conf->wfdsid=$wfdsname=1000;
    $conf->save_session();
    if ($is_prev_run ) {
       $conf->print_log("wflist: RESET=1",$conf->tmpdir);
       $conf->System_cmd("rm -rf $bswfdir/*");
    }
    $is_prev_run=0;
}
else {
    include("getwfdsid.inc");
}

echo '<table><tr><td><br>';

if (! $is_prev_run ) {
    echo <<<EOT
 &nbsp;&nbsp;Workflow :&nbsp;<select id="wfname" name="wfname" onChange="get_processors('wfname');">
<option value="0">---</option>
EOT;

    $html_hidden='';
    $filelist = "$BSWFLIB/workflows.lst";
    $fh = fopen($filelist,"r"); 
    $cnt=0;
    $helpsection = 'tutorial:wselect';

    while (!feof($fh)) {
       $line=trim(fgets($fh,1024));
       if ( preg_match('/^#/',$line) ) continue;
       $values = preg_split("/@/",$line);
	   if (!isset($values[0]) || !isset($values[1])) continue;
       $wflow=$values[0]; $name=$values[1]; $helplink=$values[2];
       if (is_readable("$BSWFLIB/$wflow/workflow.def")) {
           if (is_readable("$BSWFLIB/$wflow/workflow.acl")) {
              if (! $conf->auth_session_check ) continue;
              if ( trim('grep -E "^'.$conf->ulogin.':" '."$BSWFLIB/$wflow/workflow.acl 1>/dev/null 2>/dev/null; echo \$?") != 0 ) continue;
           }
           $cnt++;
           $selected = $wflow == $wfname ? 'selected' : '';
           if ($wflow == $wfname) $helpsection = $helplink;
           print("<option value=\"$wflow\" $selected>$name</option>");
       }
    }
    fclose($fh); 

    echo <<<EOT
</select>
&nbsp;&nbsp<input type=button value="Reset" onclick="reset_processors();">
&nbsp;&nbsp;<!--input type=button value="NEW" onclick="noaccess('NEW WORKFLOW');"-->
<img style='cursor:help;vertical-align:middle;' src='$urlroot/img/help.png' onclick="javascript:gethelp('$tutorial','$helpsection');">
EOT;
}
else {
    $labelFirst = 'imported dataset';
    $filelist = "$BSWFLIB/workflows.lst";
    $wflow=trim(`cat $bswfdir/workflow.orig`);
    $cmd = "grep -E '^$wflow' $filelist | cut -d'@' -f2";
    $wfname=trim(`$cmd`);
    $cmd = "grep -E '^$wflow' $filelist | cut -d'@' -f3";
    $helpsection=trim(`$cmd`);
    echo <<<EOT
   &nbsp;&nbsp;<b>$wfname</b>&nbsp;&nbsp;|
   &nbsp;&nbsp;Proceed from the Dataset :&nbsp;<select id="wfdsname" name="wfdsname" onChange="get_wfdataset('wfdsname');">
<option value="1000">$labelFirst</option>
EOT;
    $dir_handle = @opendir($bswfdir);
    $ds_array = array();
    while ($dsfile = readdir($dir_handle)) {
        if (!preg_match('/factors/',$dsfile) && preg_match ("/^(\d)+_\w+\.$separator_ext$/",$dsfile, $matches))
            $ds_array[$matches[1]] = $dsfile;
    }
    ksort($ds_array);
    foreach ($ds_array as $key=>$val) {
        if($conf->ds_source=='import' && $key=="0") continue;
        preg_match ("/^\d+_(\w+)\.$separator_ext$/",$val, $matches);
        $selected = $key == $wfdsname ? 'selected' : '';
        $name=$matches[1];
        if (is_readable("$BSWFLIB/$wflow/def/$name.def"))
            $name=trim(`head -1 $BSWFLIB/$wflow/def/$name.def | cut -d';' -f3 | cut -d'=' -f2`);
        echo "<option value='$key' $selected>$name</option>";
    }
    echo "</select>";
    echo <<<EOT
&nbsp;&nbsp<input type=button value="Reset" onclick="reset_processors();">
&nbsp;&nbsp<img style='cursor:help;vertical-align:middle;' src='$urlroot/img/help.png' onclick="javascript:gethelp('$tutorial','$helpsection');">
EOT;
}

echo '<br></td></tr></table><br>';

?>
