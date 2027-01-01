<?php

$file = $_GET['file'];

$WF_allzip = "all_results.zip";

if ($file==$WF_allzip && ! is_file("$bswfdir/$WF_allzip") && is_file("$bswfdir/cmd_zip.sh"))
    `cd $bswfdir; sh ./cmd_zip.sh 1>/dev/null 2>/dev/null`;

// En-têtes HTTP
if ($file==$WF_allzip)
	header("Content-Type: application/zip");
else
	header("Content-Type: application/octet-stream");
header("Content-Transfer-Encoding: binary");
header('Content-Disposition: attachment; filename="' . $file . '"');
header("Content-Length: " . filesize("$bswfdir/$file"));
header("Cache-Control: no-store, no-cache, must-revalidate");
header("Pragma: no-cache");
header("Expires: 0");

// Envoi du fichier
readfile("$bswfdir/$file");
exit;

?>