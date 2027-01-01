<?php

$sid=$conf->sid;

if ($_GET['file']) {
    $file= $_GET['file'];
    $dwnlddir=$bswfdir;
}
elseif ($_GET['asso']) {
    $file="asso_$sid.csv";
    $dwnlddir=$querydir;
}
elseif ($_GET['factors']) {
    $file="factors_$sid.csv";
    $dwnlddir=$querydir;
}
elseif ($_GET['matrix']) {
    $file="matrix_$sid.csv";
    $dwnlddir=$querydir;
}
else {
    $file="data_$sid.csv";
    $dwnlddir=$querydir;
}
    
//telechargement
header("Content-Type: application/octet-stream");
header("Content-Transfer-Encoding: binary");
header("Content-Disposition: attachment; filename=\"$file\"");
header("Expires: 0");
header("Cache-Control: no-cache, must-revalidate");
header("Pragma: no-cache");
readfile("$dwnlddir/$file");
exit(); 

?>
