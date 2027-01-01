<?php
/*
 * errorpopup.inc
 * Copyright (C) 2010 CBIB - DJ

    This file is part of X2DBI.

    X2DBI is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    X2DDBI is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with X2DBI.  If not, see <http://www.gnu.org/licenses/>.
 */

$ERRORMSG=$conf->ERRORMSG;
$conf->print_log(preg_replace('/&nbsp;/',' ',preg_replace('/<BR>/i',"; ",$ERRORMSG)),$conf->tmpdir);

$html=<<<EOT
<table width=100% cellpadding=1 cellspacing=0>
      <tr class='hcolor'>
      <!--td align='left' width='25px'><img src="$urlroot/img/bsf_icon.png" style='border: 1px solid #FFF;width:20px;height:20px;'></td-->
      <td align=left id="help_header" style="color:red; cursor:move;">&nbsp;<b>ERROR</b></td>
      <td align='right' width='21px'><img src="$urlroot/img/close.png" style="cursor:pointer;" onclick="hide_popupdiv('x2dbi_helpdiv')"></td>
</tr></table>
<fieldset class='x2dbi_helpfield'><BR><center>
<table width=100% border=0><tr><td>$ERRORMSG</td></tr></table>
</fieldset>
EOT;

$html_esc = str_replace(array("\n","\r")," ",addslashes($html));

echo <<<EOT
<script type="text/javascript">
window.parent.document.getElementById('x2dbi_helpdiv').innerHTML = "$html_esc";
window.parent.toogle(1);
window.parent.show_popupdiv('x2dbi_helpdiv','help_header');
</script>
EOT;

?>
