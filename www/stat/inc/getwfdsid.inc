<?php
/*
 * getwfdsid.inc
 * Oct. 2010
 * Daniel Jacob - CBiB
 * Save/Restore Dataset ID (onchange event on "Select Dataset" widget
 */

$post_wfdsname = isset($_POST['wfdsname']) ? $_POST['wfdsname'] : 0;
$wfdsname = isset($_GET['wfdsname']) ? $_GET['wfdsname'] : $post_wfdsname;

if (!$wfdsname && $conf->wfdsid>0)
    $wfdsname=$conf->wfdsid;
if ($wfdsname)
   $conf->wfdsid=$wfdsname;
else
   $conf->wfdsid=$wfdsname=1000; # Corresponds to the dataset from the query step
$conf->save_session();

