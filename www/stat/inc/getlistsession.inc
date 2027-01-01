<?php
/* ID getlistsession.inc v1.0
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
$myurl          = $conf->myurl;
$CSS            = $conf->CSS;

$url = "'$myurl'";

#---------------------------------------------------------------------------------------------
# Header
#<!DOCTYPE HTML PUBLIC "-//W3C//DTD HTML 4.01 Transitional//EN" "http://www.w3.org/TR/html4/loose.dtd">
#---------------------------------------------------------------------------------------------
$htmlcore = <<<EOT
<!DOCTYPE html PUBLIC "-//W3C//DTD HTML 4.01//EN" "http://www.w3.org/TR/html4/strict.dtd">
<HTML lang="en"><HEAD>
<meta http-equiv="Content-Type" content="text/html; charset=iso-8859-1">
<META http-equiv="Content-Style-Type" content="text/css">
<META http-equiv="CACHE-CONTROL" content="NO-CACHE">
<META HTTP-EQUIV="EXPIRES" CONTENT="0">
<!--LINK REL="stylesheet" TYPE="text/css" HREF="$urlroot/css/x2bswf.css"-->
<LINK REL="stylesheet" TYPE="text/css" HREF="https://maxcdn.bootstrapcdn.com/bootstrap/3.3.6/css/bootstrap.min.css">
<LINK REL="stylesheet" TYPE="text/css" HREF="https://cdn.datatables.net/1.10.12/css/dataTables.bootstrap.min.css">
<style type="text/css">
.like_button {
    background-color:#8cc0de;
    color: #FFFFFF;
    text-decoration: none;
    border: 2px outset #b3d3e6;
    font-family: Arial Unicode MS, Lucida Sans Unicode, Arial, Helvetica, sans-serif;
    font-size: 8pt;
    font-weight: bold;
    display: block;
    text-align: center;
    padding: 1px 10px 2px 10px;
    cursor: pointer;
}
.like_button:hover {
    background-color:#b3d3e6;
    color: #3f6db1;
    border: 2px outset #b3d3e6;
}
.like_button:active {
    background-color:#FFFFFF;
    color: navy;
    border:2px inset #A6BEDE;
}
</style>
<script language=JavaScript src="$urlroot/js/jquery/jquery.min.js"></script>
<script language=JavaScript src="https://cdn.datatables.net/1.10.12/js/jquery.dataTables.min.js"></script>
<script language=JavaScript src="https://cdn.datatables.net/1.10.12/js/dataTables.bootstrap.min.js"></script>
<script language=JavaScript src="$urlroot/js/utils.js" type="text/javascript"></script>
<script language=JavaScript src="$urlroot/js/stat.js" type="text/javascript"></script>
<script>
$(document).ready(function() {
    $('#sessiontab').DataTable({
    "bPaginate": true,
    "bLengthChange": false,
    "bFilter": true,
    "bInfo": false,
    "bAutoWidth": false
    });
} );
</script>
</HEAD>
<BODY>
EOT;

if ($conf->auth_session) {
   include('listsessions.inc');
   $htmlcore .= $html_list_sessions;
}

$htmlcore .= <<<EOT
</BODY>
</HTML>
EOT;

echo $htmlcore;

?>


