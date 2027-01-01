<?php
/*
 * getdeletesession.inc
 * August 6th 2019
 * Daniel Jacob - INRA
 * Delete a session
 */
 
# Populate some variables
$sessid   = $_GET['session']   ? $_GET['session']   : $_POST['session'];
$conf->delete_workspace($sessid);

echo "OK";

?>