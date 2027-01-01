<?php
/*
 * getsavesession.inc
 * Oct. 2010
 * Daniel Jacob - CBiB
 * Save Session
 */

# Populate some variables
$sessid     = $conf->sessid;
$descr      = $_GET['descr']      ? $_GET['descr']     : $_POST['descr'];

$header = <<<EOT
<table width=100% cellpadding=1 cellspacing=0>
<tr class='hcolor'>
    <td align=left class='C6' id="loadsave_header" style="cursor:move;">&nbsp;<b>SAVE Session</b></td>
    <td align='right' width='21px'><img src="$urlroot/img/close3.png" onclick="hide_popupdiv('x2dbi_loadsave')"></td>
</tr></table>
<fieldset class='x2dbi_popupfield'>
EOT;

$sessdir=$conf->sessdir.'/'.$conf->sessid;
$MSG='';
$jscode='';

do {
    if ( ! $conf->SAVE_SESSION  ) {
       $MSG="ERROR : You have not acces to this fonctionnality";
       break;
    }
    if ( $conf->USER_MGT && ! $conf->auth_session_check  ) {
       $MSG="ERROR : You have not acces to this fonctionnality<BR>You have to login ";
       break;
    }

    if ($conf->ds_source=='import' && !is_readable("$querydir/$chk_matrix_file")) {
       $MSG="ERROR : YOU MUST UPLOAD A VALID DATA TABLE BEFORE SAVING YOUR SESSION ";
       break;
    }

    if ( !($conf->sessid && $conf->sid && is_dir($tmpdir) && is_dir($conf->sessdir)) ) {
       $MSG="ERROR: Something wrongs - may be bad access rights";
       break;
    }
    if (strlen($descr)) {
       $jscode=<<<EOT
<script type="text/javascript">window.parent.document.getElementById('descr').innerHTML = "$descr";</script>
EOT;
       
       # Get Public access 
       foreach ($conf->pub_vars as $var) $conf->pub_values[$var] = $_GET[$var] ? $_GET[$var] : $_POST[$var];

       $conf->set_descr($descr);
       $conf->save_workspace();
       $MSG="YOUR SESSION '$sessid' HAS BEEN SAVED<BR>";
       break;
    }

    $descr=$conf->get_descr();

} while(0);


if (strlen($MSG)) {
   echo <<<EOT
   $jscode
   $header
<center><BR><BR>$MSG<BR><BR>
<form><input type=button value="Close" onclick="hide_popupdiv('x2dbi_loadsave')"></form></center><BR><BR>
</fieldset>
EOT;
   exit;
}

$html_params="";
foreach ($conf->pub_vars as $var) {
     $label = $conf->pub_labels[array_search($var, $conf->pub_vars)];
     $value = $conf->pub_values[$var];
     $checked = $value==1 ? 'checked' : '';
     $html_params .= "<tr><td align='right' width='300px'>$label</td>";
     $html_params .= "<td align='left'><input id='$var' type='checkbox' name='$var' value='$value' $checked></td></tr>";
}

echo <<<EOT
$header
<fieldset class='x2dbi_popupfield'>
<form><table>
<tr><td colspan=2>&nbsp</td></tr>
<tr>
   <td colspan=2 align="left" style='font-size : 1.2em;'>Description of the Session $sessid</td>
</tr>
<tr>
   <td colspan=2 align="left" style='font-size : 1.2em;'><input id="SAVE_descr" type=text name="descr" value="$descr" size="68"></td>
</tr>
<tr><td colspan=2>&nbsp</td></tr>
<tr><td colspan=2 align="left" style='font-size : 1.2em;'>Public privileges</td></tr>
$html_params
<tr><td colspan=2>&nbsp</td></tr>
<tr>
   <td  colspan=2 align="center">
      <input type=button value="Save" onclick="do_save_session(1)">
      <input type=button value="Abort" onclick="hide_popupdiv('x2dbi_loadsave')">
   </td>
</tr>
</table></form>
EOT;

?>