<?php

# Nom du fichier: index.php
# Auteur(s): D.JACOB 
# Date: 07/06/2008
# Copyright: (c) CBiB - 2008
#
/*

   http:// ... /bsflow/view/XXXX  short url for  http:// ... /bsflow/session/SESS_XXXX

*/

session_start();
date_default_timezone_set('Europe/Paris');

ini_set("include_path", ".:/usr/share/php");

include_once ('stat/inc/Set_Config.inc');
$set = new Set_Config(array('-conf'=>"conf/x2bswf.conf",'-global'=>FALSE));
$URLBASE = $set->URLBASE;

# Example : http://[dev.]biostatflow.org/?session=G633
if ($_GET['session']) {
     $url=$URLBASE.dirname($_SERVER['SCRIPT_NAME']).'/session/SESS_'.$_GET['session'];
     header("Location: $url");
     exit(0);
}

# Example : http://[dev.]biostatflow.org/?dbid=meryb
if ($_GET['dbid']) {
     $url=$URLBASE.dirname($_SERVER['SCRIPT_NAME']).'/session/SESS_create?dbid='.$_GET['dbid'];
     header("Location: $url");
     exit(0);
}

if (!preg_match('/Apache.+1.3/',$_SERVER["SERVER_SOFTWARE"]) && $_SERVER['PATH_INFO']) {

    # Add 'SESS_' prefix to the session ID if not present yet
    $options = explode("/",$_SERVER['PATH_INFO']);
    if (!preg_match('/^SESS_/',$options[1]))
        $options[1]= "SESS_".$options[1];

    # Build the new URL
    $url=$URLBASE.dirname($_SERVER['SCRIPT_NAME']).'/session'.join("/",$options);
    if (strlen($_SERVER["QUERY_STRING"]))
        $url .= '?'.$_SERVER["QUERY_STRING"];

    header("Location: $url");
    exit(0);
}

include ('stat/inc/config.inc');
include ('stat/inc/main.inc');

?>
