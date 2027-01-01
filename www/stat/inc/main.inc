<?php
/* ID main.inc v1.0
 * Copyright (C) 2011 CBIB - DJ

    This file is part of X2BSWF.

    X2BSWF is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    X2BSWF is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with X2BSWF.  If not, see <http://www.gnu.org/licenses/>.
 */

# Populate some variables
$sessid         = $conf->sessid;
$sessdescr      = $conf->get_descr();

$ds_source      = $conf->ds_source;
$onlycore       = $conf->onlycore;
$onlyresults    = $conf->onlyresults;
$reload_session = $conf->reload_session;
$new_session_b  = $conf->new_session_b;
$save_session_b = $conf->save_session_b;
$myurl          = $conf->myurl;
$CSS            = $conf->CSS;

if ($onlycore)        $myurl .= '/onlycore';
if ($onlyresults)     $myurl .= '/onlyresults';
if (!$conf->viewRlog) $myurl .= '/noviewRlog';
if (!$conf->EXPORT)   $myurl .= '/noEXPORT';
$url = "'$myurl'";

# GUI parameters
$display = $onlycore==0 ? 'visible' : 'hidden';
$htmlcore = '';
$corestyle = ($onlycore)    ? 'style="left: 0px"' : '';
$corestyle = ($onlyresults) ? 'style="top:10px; left: 0px"' : $corestyle;
$logoheight = (!$onlyresults) ? 'style="height: 40px"' : '';

#---------------------------------------------------------------------------------------------
# Header
#<!DOCTYPE HTML PUBLIC "-//W3C//DTD HTML 4.01 Transitional//EN" "http://www.w3.org/TR/html4/loose.dtd">
#---------------------------------------------------------------------------------------------
$htmlcore .= <<<EOT
<!DOCTYPE html PUBLIC "-//W3C//DTD HTML 4.01//EN" "http://www.w3.org/TR/html4/strict.dtd">
<!--start_head-->
<HTML lang="en"><HEAD><TITLE>BioStatFlow $x_version - Statistical Analysis Workflow for "Omics" Data</TITLE>
<meta http-equiv="Content-Type" content="text/html; charset=iso-8859-1">
<META http-equiv="Content-Style-Type" content="text/css">
<META http-equiv="Cache-Control" Content="no-cache">
<META http-equiv="Pragma" Content="no-cache">
<META http-equiv="Cache" Content="no store">
<META http-equiv="Expires" Content="0">
<LINK REL="icon" type="image/png" href="$urlroot/img/bsf_icon.png" />
<LINK REL="stylesheet" TYPE="text/css" HREF="$urlroot/css/prettify.css">
<link rel="stylesheet" href="//code.jquery.com/ui/1.12.1/themes/base/jquery-ui.css">
<LINK REL="stylesheet" TYPE="text/css" HREF="$urlroot/css/$CSS">
<!-- Bootstrap >
<link href="../../dist/css/bootstrap.min.css" rel="stylesheet">
<link href="../../dist/css/bootstrap-theme.min.css" rel="stylesheet">
<link href="../../assets/css/ie10-viewport-bug-workaround.css" rel="stylesheet"-->
<script type="text/javascript" language="JavaScript">
var url = $url;
var MP_PATH='$urlroot';
window.MP_PATH=MP_PATH;
(function(i,s,o,g,r,a,m){i['GoogleAnalyticsObject']=r;i[r]=i[r]||function(){
(i[r].q=i[r].q||[]).push(arguments)},i[r].l=1*new Date();a=s.createElement(o),
m=s.getElementsByTagName(o)[0];a.async=1;a.src=g;m.parentNode.insertBefore(a,m)
})(window,document,'script','https://www.google-analytics.com/analytics.js','ga');
ga('create', 'UA-56824330-1', 'auto');
ga('send', 'pageview');
</script>
<script language=JavaScript src="$urlroot/js/jquery/jquery.min.js"></script>
<script language=JavaScript src="$urlroot/js/jquery/jquery-ui.min.js"></script>
<script language=JavaScript src="$urlroot/js/utils.js" type="text/javascript"></script>
<script language=JavaScript src="$urlroot/js/stat.js" type="text/javascript"></script>
<script language=JavaScript src="$urlroot/js/bswf.js" type="text/javascript"></script>
<script language=JavaScript src="$urlroot/js/autocompletion.js" type="text/javascript"></script>
<script language=JavaScript src="$urlroot/js/dragdrop.js" type="text/javascript"></script>
<script language=JavaScript src="$urlroot/js/pretty/prettify.js"></script>
<script type="text/javascript" language="JavaScript">
sessid = "$sessid";
reload_session = $reload_session;
new_session = $new_session_b;
save_session = $save_session_b;
onlycore = $onlycore;
onlyresults = $onlyresults;
ds_source="$ds_source";
</script>
</HEAD>
<BODY onkeydown="blockenterkey(event);">
<DIV class='x2dbi_maindiv' style="top:0px;">
EOT;

#---------------------------------------------------------------------------------------------
# Top & Menu div
#---------------------------------------------------------------------------------------------
$htmlcore .= <<<EOT
<DIV class='x2dbi_top' id="x2dbi_top">
EOT;

if (!$onlyresults) $htmlcore .= <<<EOT
<DIV class='x2dbi_logo  x2dbi_shadow1 x2dbi_bg' $logoheight id='x2dbi_logo'>
   <TABLE BORDER=0 ALIGN=center WIDTH=90%><TR><TD align='center'>
          <span class='x2dbi_logo' style='font-size:22px;color:#AA0088;'>
               Bio<span style='font-size:22px;color:#FFFFFF;'>Stat</span>Flow
           </span>
   </TD></TR></TABLE>
</DIV>
EOT;

$htmlcore .= <<<EOT
<DIV class='x2dbi_menu x2dbi_bg' id="x2dbi_menu">
EOT;

if (!$onlyresults) $htmlcore .= <<<EOT
<DIV class='x2dbi_onglet1 x2dbi_bg' id="x2dbi_onglet1" style="left: 5px;" onclick="toogle(1);">
Dataset
</DIV>

<DIV class='x2dbi_onglet1 x2dbi_bg' id="x2dbi_onglet2" style="left: 87px;" onclick="toogle(2);">
Workflow
</DIV>

<DIV class='x2dbi_onglet1 x2dbi_bg' id="x2dbi_onglet3" style="left: 169px;" onclick="toogle(3);">
Results
</DIV>
<DIV class='x2dbi_button' id="x2dbi_button7" style="left: 290px; visibility:hidden; white-space : nowrap">
<!--center><a href="$myurl/new" class='like_button  x2dbi_bg x2dbi_shadow1' style="width: 70px; height: 13px;">New Session</a></center-->
<center><form><input class='like_button  x2dbi_bg x2dbi_shadow1' type="button" onclick="javascript:goURL('$myurl/new');" value="New Session"></form></center>
</DIV>
<DIV class='x2dbi_button' id="x2dbi_button8" style="left: 390px; visibility:hidden;">
<center><form><input class='like_button  x2dbi_bg x2dbi_shadow1' type="button" onclick="javascript:do_save_session(0);" value="Save Session"></form></center>
</DIV>

<DIV class='x2dbi_button' id="x2dbi_button6" style="left: 600px; visibility:hidden;">
<center><form><input type="button" onclick="javascript:getstop();" value="STOP" style="color:#FF0000; z-index: 12;"></form></center>
</DIV>
<DIV class='x2dbi_button' id="bUploadStop" style="left: 600px; visibility:hidden;">
<center><form><input type="button" onclick="javascript:getUploadStop();" value="STOP" style="color:#FF0000; z-index: 12;"></form></center>
</DIV>
EOT;

if ($onlyresults) $htmlcore .= <<<EOT
<div class="x2dbi_title" style="left: -180px;">
   <TABLE BORDER=0 ALIGN="left"><TR>
       <TD><a href="http://biostatflow.org" target="_blank"><img style='width: 40px; vertical-align:middle' src="$urlroot/img/bsf_icon.png"></a></TD>
       <TD>&nbsp;&nbsp;$sessid - $sessdescr </TD>
   </TR></TABLE>
</div>

EOT;

if (!$onlyresults) $htmlcore .= <<<EOT
<DIV class="x2dbi_help" style="right: 0px; visibility:visible;">
    <TABLE border=0 align=center><TR><TD>
        <form><input class='like_button x2dbi_shadow1' type="button" onclick="javascript:gethelp('$tutorial','');" value="Help"></form>
    </TD></TR></TABLE>
</DIV>  

<div class='x2dbi_bar x2dbi_shadow2'></div>
EOT;

$htmlcore .= <<<EOT
</DIV>
</DIV>
EOT;


#---------------------------------------------------------------------------------------------
# Gauche div
#---------------------------------------------------------------------------------------------
if (!$onlyresults) $htmlcore .= <<<EOT
<DIV class='x2dbi_gauche' id="x2dbi_gauche" style="visibility:$display;">

<DIV class=x2dbi_pied>
  <center><b>v.$x_version $copyright</b></center>
</DIV>
<DIV class="fond_gauche x2dbi_shadow1" id="fond_gauche">
<DIV class='x2dbi_datasets' id='x2dbi_datasets'></DIV>
</DIV>
</DIV>
EOT;

#---------------------------------------------------------------------------------------------
# Core div
#---------------------------------------------------------------------------------------------
$htmlcore .= <<<EOT
<DIV class='x2dbi_corediv' id='x2dbi_corediv' $corestyle>
<DIV class="overlay" id="overlay" style="visibility:hidden;"></DIV>
<DIV class='x2dbi_opdiv2' id="x2dbi_option3"  style="visibility:hidden;">
       <fieldset class="bcolor  x2dbi_bg x2dbi_shadow1">
       <div class="bcolor">
       <br>&nbsp;&nbsp;<div id="params_liste"><i>No results</i></div><br>
       </div>
       </fieldset>
</DIV>
EOT;

# Option1
if (!$onlyresults) {

    $htmlcore .= <<<EOT
<DIV class='x2dbi_step' id="x2dbi_step"></DIV>

<DIV class='x2dbi_opdiv1' id="x2dbi_option4"  style="visibility:visible;">
</DIV>

<DIV class='x2dbi_opdiv1' id="x2dbi_option1"  style="visibility:hidden;">
    <DIV class="x2dbi_dataset_choice" id="x2dbi_dataset_choice">
    <fieldset class='BDIV2 x2dbi_bg x2dbi_shadow1'>
        <form id="seldsform">

<table style='width:100%; line-height: 1.9; font: 1.2em Verdana, Arial, Helvetica, sans-serif'>
<tr><td>&nbsp;&nbsp;</td></tr>
<tr><td> <b>BioStatFlow</b>:<font color="#000">&nbsp;&nbsp;Statistical Analysis Workflow for "OMICS" Data</font><br><hr><br></td></tr>
<tr><td>
<table><tr><td><img src='$urlroot/img/nstep.png'>&nbsp;</td>
<td><a href="$myurl/create" class='like_button' style="font-size:14pt; width: 200px;">Start a new session</a></td>
<td>&nbsp;&nbsp;<img style='cursor:help;vertical-align:bottom;' src='$urlroot/img/help.png' onclick="javascript:gethelp('$tutorial','tutorial:startsession');">
</td></tr></table>
</td></tr>
EOT;

if (! $conf->auth_session) {
    $htmlcore .= <<<EOT

<tr><td>&nbsp;&nbsp;</td></tr>
<tr><td>
    <font color="#000">You can work on a previous session</font>&nbsp;-&nbsp;
    <b>Session ID:&nbsp;</b><input id='sessionfield' type='text' value="$sessid" name='session' size=15 autocomplete='on'>
    <input type='button' name='Session' value='Load' onclick="document.location='$myurl/SESS_'+session.value">
</td></tr>

<tr><td>
<br><center>See the <a href="javascript:gethelp('$tutorial','tutorial:start');">Quick tutorial online</a>.</center>
</td></tr>
EOT;
}

    $htmlcore .= <<<EOT
<tr><td>
<br><br><!--hr><br-->
<span id="frontpanel">
EOT;

if (! $conf->auth_session) {
    $htmlcore .= <<<EOT
<hr><br>
<b>BioStatFlow</b><font color="#000"> facilitates access to statistical tools for biologists
that are not specialists. It has been designed to execute statistical analyses sequentially, 
i.e. a linear chain of statistical analysis, so-called <i>Workflow</i> in BioStatFlow
</font><br><br>

<b>BioStatFlow</b><font color="#000"> helps disseminate the results of statistical analyzes by saving them in a 
persistent session so that they can be fully restored. You can thus provide the ID of your session when publishing results.
</font><br><br>

<b>BioStatFlow</b><font color="#000"> allows bioinformaticians to easily integrate a new method of statistical analysis
 in a workflow, or even create their own workflows.
</font>
<br><br><hr><br>
EOT;
}

if ($conf->auth_session) {

$htmlcore .= <<<EOT
<div>
<iframe id="listsession" src="$myurl?func=listsession" width="920px" height="550px" frameborder=0 scrolling="no" style="overflow: auto;"></iframe>
</div>
EOT;
}

$htmlcore .= <<<EOT
</span>
<br><br>
</td></tr>
EOT;

$htmlcore .= <<<EOT
<tr><td align='center'><table width='95%' align='center'>
<tr valign='middle' align='center'>
<td><a href='http://www.inra.fr/' target='_blank'><img src='$urlroot/img/logo_INRAE_medium.png' width='120px' alt='INRA'></a></td>
</tr></table>
</td></tr>
</table>

    </form></fieldset><br>
<b>This application is optimized for:&nbsp;</b>
<a href="https://www.google.com/chrome" target="_blank"><img width=60 style='vertical-align:middle' src="$urlroot/img/chrome.png"></a>
    </DIV>
</DIV>
EOT;

}

# Option2, loadsave, helpdiv, waitdiv
$htmlcore .= <<<EOT
<DIV class='x2dbi_opdiv1' id="x2dbi_option2"  style="visibility:hidden; top:32px">
<script type="text/javascript">
<!--
var graphicre = /^(.*\/)?w[a-z]+\.png$/;
var numcats = 1;
var numfeeds = new Array;
   numfeeds[0] = 0;
   numfeeds[1] = 0;
   numfeeds[2] = 0;
-->
</script>
<fieldset class="BDIV2 x2dbi_bg x2dbi_shadow1"><legend>Selection</legend><DIV id="bswf_select">
<br>&nbsp;&nbsp;<div id="params_liste"><i>No selection</i></div><br>
</DIV></fieldset><DIV id="bswf_procs"></DIV></fieldset>
</DIV>

<DIV class="x2dbi_popupdiv x2dbi_shadow1" ID="x2dbi_loadsave" style="visibility:hidden; zIndex:100;top: 150px;left: 100px;width: 600px;"></DIV>

<DIV class="x2dbi_popupdiv x2dbi_shadow1" ID="x2dbi_helpdiv" style="visibility:hidden;z-index: 10;top: 150px;left:200px;"></DIV>

<DIV class="x2dbi_waitdiv information_block" ID="x2dbi_myWAIT" style="zIndex:1000; visibility:visible;">
<TABLE border=0 align=center><TR>
<TD><img src="$urlroot/img/loading.gif"></TD>
<TD width=20></TD><TD><font size=+1> please wait .... </font></TD>
</TR></TABLE>
</DIV>

</DIV>
</DIV>
<script type="text/javascript">window.onload=setTimeout("bswf_init()",200);</script>
</BODY>
</HTML>
EOT;

echo $htmlcore;
#flush();

# Si Errreur ...
if ($conf->error)
   include('errorpopup.inc');

#flush();

?>
