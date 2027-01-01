<?php
/*
 * listsessions.inc
 * July. 2013
 * Daniel Jacob - INRA
 * Get the list of sessions of the login user
 */

# Populate some variables
$sessid   = $conf->sessid;
$sessdir  = $conf->sessdir;
$myurl    = $conf->myurl;

$dir_handle = @opendir($sessdir);
$toogle=0;
$html_add_col = $conf->ulogin=='admin' ? "<th width='70px' class='xTH'>User</th>" : '';
$len_descr_col = $conf->ulogin=='admin' ? '480px' : '550px';

$html_list_sessions = "<center><table id=\"sessiontab\" class=\"table table-striped table-bordered\" cellspacing=\"0\" width=\"100%\">";
$html_list_sessions.= "<thead><tr>";
$html_list_sessions.= "<th></th>";
$html_list_sessions.= "<th>Session ID</th>";
if ($conf->USER_MGT) $html_list_sessions.= "<th>User</th>";
$html_list_sessions.= "<th>Date</th><th>Description</th></tr></thead><tbody>";

while ($entry = readdir($dir_handle)) {
      $session_file = "$sessdir/$entry/".$conf->SESSION_FILE;
      if (!is_dir("$sessdir/$entry") || ! is_file($session_file)) continue;
      $obj = trim(`cat $session_file`);
      $self=$conf->myUnserialize_object($obj);
      if ( $conf->USER_MGT && $conf->ulogin!=$conf->admin && ($self->ulogin!=$conf->ulogin || $self->xlp_encoded!=$conf->xlp_encoded) ) continue;
      $filedescr="$sessdir/$entry/".$conf->sessdescr;
      $descr='none'; $date='-';
      if (is_readable($filedescr)) {
         $descr=`cat $filedescr`;
         $date=date ("m/d/y H:i:s", filemtime($filedescr));
      }
      $html_add_col  = $conf->ulogin==$conf->admin ? "<td>".$self->ulogin.'</td>' : '';
      $html_list_sessions .="<tr>";
      $html_list_sessions .="<td><button class=\"like_button\" id='DEL_$entry' type=\"button\" onclick=\"javascript:delete_session('$entry');\">DEL</button></td>";
      $html_list_sessions .= "<td><a href=\"$myurl/SESS_$entry\" target=\"_parent\">$entry</a></td>";
      if ($conf->USER_MGT) $html_list_sessions.= "<td>".$self->ulogin."</td>";
      $html_list_sessions .= "<td>$date</td><td>$descr</td>";
      $html_list_sessions .="</tr>";
}

$html_list_sessions .= "</tbody></table></center>";


?>
