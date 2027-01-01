<?php

include ('libworkflow.inc');

# Populate some variables
$BSWFLIB = $conf->BSWFDIR;

$separator_char = $conf->separator_list[$conf->separator];
$separator_ext = $conf->separator_ext[$conf->separator];

# Previous run ?
$is_prev_run=file_exists("$bswfdir/input.dat") or (file_exists("$bswfdir/0_factors.".$separator_ext) && file_exists("$bswfdir/0_dataset.".$separator_ext));

if (! $is_prev_run ) {
    echo "0";
}
else {
    write_workflow ($bswfdir);

    $filelist = "$bswfdir/workflow.params";
    $fh = fopen($filelist,"r"); 
    $gends_run_idx=0;
    $procds_idx=0;
    $wflow=trim(`cat $bswfdir/workflow.orig`);
    while (!feof($fh)) {
       $line=trim(fgets($fh,1024));
       $values = preg_split("/@/",$line);
       list($id,$procname) = preg_split("/:/",$values[0]);
       $params = preg_split("/;/",$values[1]);
       $launch = preg_split("/=/",$params[0]);
       $dsfile = "$bswfdir/$id"."_$procname.".$separator_ext;
       if (is_readable("$BSWFLIB/$wflow/def/$procname.def")) {
           if (is_readable($dsfile)) $gends_run_idx++;
           if ($launch[1] == "1" && is_readable($dsfile)) $procds_idx=$gends_run_idx;
       }
    }
    fclose($fh); 

    echo "$procds_idx";
}
?>
