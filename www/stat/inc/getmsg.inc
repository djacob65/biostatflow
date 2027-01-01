<?php

$cat = $_GET['cat']  ? $_GET['cat']   : $MY_POST['cat'];

$header = <<<EOT
<table width=100% cellpadding=1 cellspacing=0>
<tr class='hcolor'>
    <td align=left class='C6' id="loadsave_header" style="cursor:move;">&nbsp;<b>$cat</b></td>
    <td align='right' width='21px'><img src="$urlroot/img/close3.png" onclick="hide_popupdiv('x2dbi_loadsave')"></td>
</tr></table>
<fieldset class='x2dbi_popupfield'>
EOT;

$MSG="<b>SORRY</b><BR>You have not acces to this fonctionnality<BR>You have to login as the owner of the project";
echo "$header";
echo <<<EOT
<center><BR><BR>$MSG<BR><BR>
<form><input type=button value="Close" onclick="hide_popupdiv('x2dbi_loadsave')"></form></center><BR><BR>
</fieldset>
EOT;
