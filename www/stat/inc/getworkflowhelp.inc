<?php

# Populate some variables
$BSWFLIB = $conf->BSWFDIR;

$procname      = $_GET['procname']       ? $_GET['procname']      : $_POST['procname'];
$proclabel     = $_GET['proclabel']      ? $_GET['proclabel']     : $_POST['proclabel'];


$html_res = '';
# Gets the content of the analysis description
$wflow=trim(`cat $bswfdir/workflow.orig`);
$help_file = "$BSWFLIB/$wflow/doc/$procname.xml";

if (is_readable("$help_file")) {
    $CMD=$conf->perldir."/parser_xml_help.pl $help_file";
    $status = $conf->System_cmd("perl $CMD 1>$querydir/tmp_help.html","$querydir/parser.err");
    if ($status==0)
       $html_res .= $conf->print_out("$querydir/tmp_help.html");
}
else {
    $conf->ERRORMSG .= "ERROR: $help_file seems not available!";
    $conf->error++;
}

if ($conf->error) {
    include('errorpopup.inc');
    echo $html;
    exit;
}

echo <<<EOT
<table width=100% cellpadding=1 cellspacing=0>
<tr class='hcolor'>
    <td align=left class='C6' id="help_header" style="cursor:move;">&nbsp;<b>Help - $proclabel analysis</b></td>
    <td align='right' width='21px'><img src="$urlroot/img/close3.png" style="cursor:pointer;" onclick="hide_popupdiv('x2dbi_helpdiv')"></td>
</tr></table>
<fieldset class='x2dbi_popupfield'>
<BR><center>$html_res
</fieldset>
EOT;

?>
