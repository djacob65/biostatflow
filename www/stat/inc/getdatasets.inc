<?php
/* ID x2bswf_config.inc v1.0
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

# Persistant Session ID
$sessid = $conf->sessid;

echo <<<EOT
  <TABLE BORDER=0 WIDTH=100%>
EOT;


# Condition0: User management AND !onlycore
$cond1 = $conf->USER_MGT && !$conf->onlycore;

# Condition2: Uploaded dataset
$cond2 = $conf->ds_source=='import' ? 1 : 0;

if ($conf->DEBUG) $conf->print_log(sprintf("auth_session_check = %d",$conf->auth_session_check),$conf->tmpdir);

# Login / password
if ( $cond1 && $cond2 ) {
    # Login not Check
    if (! $conf->auth_session_check ) {
        echo <<<EOT
    <TR><TD><div id='loginpass'>
    <fieldset class='x2dbi_attr_select x2dbi_bg'>
        <legend style='font-size:10pt;font-weight:bold'>Authentication</legend><br>
        <table align='center'>
        <tr><td class='x2dbi_signin'><a href"#" onclick="javascript:do_sign_in(0);">Register</a></td></tr>
        <tr><td><input type='button' value='Log in' onclick="getlogin()"></td></tr>
        </table>
        <br>
    </fieldset>
    </div></TD></TR>
EOT;
    }
    # Login and password are valid.
    else { 
       $ulogin=$conf->ulogin;
       echo <<<EOT
    <TR><TD><div id='loginpass'>
    <fieldset class='x2dbi_attr_select x2dbi_bg'>
        <legend style='font-size:10pt;font-weight:bold'>Authentication</legend>
        <table align='center'>
              <tr><td align='center' height="2px"></td></tr>
              <tr><td align='center'><b>Logged as<br><span class='loginname'>$ulogin</span></b></td></tr>
              <tr><td align='center'><input type="button" value="Logout" onclick="getlogout()"></td></tr>
              <tr><td align='center' height="2px"></td></tr>
        </table>
    </fieldset></div></TD></TR>
EOT;
    }
}

# Session ID 
if (strlen($sessid)) {
    $descr=$conf->get_descr();
    echo <<<EOT
        <TR><TD><div id='session'>
            <fieldset class='x2dbi_attr_select x2dbi_bg'>
            <legend style='font-size:10pt;font-weight:bold'>Session</legend><br>
                <table align='center'>
                    <tr><td><b>$sessid</b></td></tr>
                </table>
            <br>
            </fieldset>
        </div></TD></TR>
        <TR><TD><div>
            <fieldset class='x2dbi_attr_select x2dbi_bg'>
            <legend style='font-size:10pt;font-weight:bold'>Description</legend><br>
                <table align='center'>
                    <tr><td align='center'><b><span id='descr'>$descr</span></b></td></tr>
                </table>
            <br>
            </fieldset>
        </div></TD></TR>
EOT;
}

echo "</TABLE>";

?>
