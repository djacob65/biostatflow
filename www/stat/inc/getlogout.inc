<?php
# Logout

$loginform = <<<EOT
    <fieldset class='x2dbi_attr_select'>
      <legend style='font-size:10pt;font-weight:bold'>Authentication</legend><br>
      <table align='center'>
        <tr><td class='x2dbi_signin'><a href"#" onclick="javascript:do_sign_in(0);">Register</a></td></tr>
         <tr><td><input type='button' value='Log in' onclick="getlogin()"></td></tr>
      </table>
      <br>
    </fieldset>
EOT;

$conf->reset_auth(1);
$conf->save_session();

$loginform_esc = str_replace(array("\n","\r")," ",addslashes($loginform));

if (strlen($conf->sessid)==0) {
    $html_panel = "<center><img width='600px' src='$urlroot/img/wordscloud.png'></center>";
    $html_panel_esc = str_replace(array("\n","\r")," ",addslashes($html_panel));
    echo <<<EOT
<script type="text/javascript">
document.getElementById('loginpass').innerHTML = "$loginform_esc";
document.getElementById('frontpanel').innerHTML = "$html_panel_esc";
hide_popupdiv('x2dbi_loadsave');
</script>
EOT;
}
else
    echo <<<EOT
<script type="text/javascript">
document.getElementById('loginpass').innerHTML = "$loginform_esc";
hide_popupdiv('x2dbi_loadsave');
</script>
EOT;

?>
