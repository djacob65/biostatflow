<?php
/*
 * getlogin.inc
 * Oct. 2010
 * Daniel Jacob - CBiB
 * Login
 */

# Populate some variables
$sessid         = $conf->sessid;

$Login    = $_GET['PU_login']    ? $_GET['PU_login']   : $_POST['PU_login'];
$Passwd   = $_GET['PU_passwd']   ? $_GET['PU_passwd']  : $_POST['PU_passwd'];
$Msg='';


$logoutform = <<<EOT
<fieldset class='x2dbi_attr_select x2dbi_bg'>
<legend style='font-size:10pt;font-weight:bold'>Authentication</legend>
<table align='center'>
   <tr><td align='center' height="2px"></td></tr>
   <tr><td align='center'><b>Logged as<br><span class='loginname'>$Login</span></b></td></tr>
   <tr><td align='center'><input type="button" value="Logout" onclick="getlogout()"></td></tr>
   <tr><td align='center' height="2px"></td></tr>
</table>
</fieldset>
EOT;

if (strlen($Login) && strlen($Passwd)) {
   $conf->xlp_encoded_tmp = base64_encode($Login.':'.$Passwd);
   $lp_ok=$conf->set_authentification();
   $conf->save_session(0);
   if (!$lp_ok)
      $Msg='Bad Login/Password';
   else {
      $Msg='OK Login/Password';
      $logoutform_esc = str_replace(array("\n","\r")," ",addslashes($logoutform));
      if (strlen($sessid)==0) {
          echo <<<EOT
<script type="text/javascript">
document.location.reload(true);
</script>
EOT;
      }
      else
          echo <<<EOT
<script type="text/javascript">
document.getElementById('loginpass').innerHTML = "$logoutform_esc";
hide_popupdiv('x2dbi_loadsave');
</script>
EOT;
      exit;
   }

}

if ($conf->DEBUG) $conf->print_log(sprintf("Msg = %s",$Msg),$conf->tmpdir);
#if ($conf->DEBUG) $conf->print_log(sprintf("Login=%s, Password=%s, Encoded=%s, MD5=%s",
#            $Login,$Passwd,base64_encode($Login.':'.$Passwd),trim(`echo '$Passwd' | /usr/bin/openssl dgst -md5 | cut -d '=' -f2`)),$conf->tmpdir);

$html_form= <<<EOT
<center>
<table width=100% cellpadding=1 cellspacing=0>
<tr class='hcolor'>
    <td align=left class='C6' id="loadsave_header" style="cursor:move;">&nbsp;<b>Login</b></td>
    <td align='right' width='21px'><img src="$urlroot/img/close3.png" style="cursor:pointer;" onclick="hide_popupdiv('x2dbi_loadsave')"></td>
</tr></table>
<fieldset class='x2dbi_popupfield'>
<form><table cellpadding=10 cellspacing=10>
<tr>
   <td align="right" style='width:25%; font-size : 1.8em;'>&nbsp;Login&nbsp;:&nbsp;</td>
   <td><input ID="PU_login" type=text name="login" value="$Login" size=50></td>
</tr>
<tr>
   <td align="right" style='width:25%; font-size : 1.8em; '>&nbsp;Password&nbsp;:&nbsp;</td>
   <td><input ID="PU_passwd" type=password name="password" value="" size=20></td>
</tr>
<tr><td><center><input type=button value="OK" onclick="getlogin(1)">
<input type=button value="Close" onclick="hide_popupdiv('x2dbi_loadsave')">
</td>
<td align="right"><a href"#" onclick="javascript:do_sign_in(0);">Register</a></td>
</tr>
</table>
<span style='color: #FF0000; font-size : 1.2em; '>$Msg</span>
</form>
</fieldset>
EOT;

echo $html_form;

?>