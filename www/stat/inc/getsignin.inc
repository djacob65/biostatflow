<?php
/*
 * getlogin.inc
 * Oct. 2010
 * Daniel Jacob - CBiB
 * Login
 */
require ("/usr/share/php/libphp-phpmailer/PHPMailerAutoload.php");

$SMTP_Host = $conf->SMTP_Host;
$SMTP_Addr = $conf->SMTP_Addr;
$SMTP_User = $conf->SMTP_User;
$SMTP_Pass = $conf->SMTP_Pass;
$SMTP_Name = $conf->SMTP_Name;
$SMTP_Port = $conf->SMTP_Port;
$SMTP_Secure = $conf->SMTP_Secure;

# Populate some variables
$sid      = $conf->sid;
$url      = $conf->myurl;
$myip     = $conf->get_ip();
$date     = date('r');

$Flg      = $_GET['PU_flg']      ? $_GET['PU_flg']     : $_POST['PU_flg'];
$Email    = $_GET['PU_email']    ? $_GET['PU_email']   : $_POST['PU_email'];
$Login    = $_GET['PU_login']    ? $_GET['PU_login']   : $_POST['PU_login'];
$Passwd   = $_GET['PU_passwd']   ? $_GET['PU_passwd']  : $_POST['PU_passwd'];
$Passwd2  = $_GET['PU_passwd2']  ? $_GET['PU_passwd2'] : $_POST['PU_passwd2'];
$vercode  = $_GET['PU_vercode']  ? $_GET['PU_vercode'] : $_POST['PU_vercode'];
$Msg='';

$html_header= <<<EOT
<center>
<table width=100% cellpadding=1 cellspacing=0>
<tr class='hcolor'>
    <td align=left class='C6' id="loadsave_header" style="cursor:move;">&nbsp;<b>Register</b></td>
    <td align='right' width='21px'><img src="$urlroot/img/close3.png" onclick="hide_popupdiv('x2dbi_loadsave')"></td>
</tr>
</table>
EOT;

do {
   #--------------------------------------------------
   # Do some check on received data, before validation
   #--------------------------------------------------
   if (!$Flg) break;

   if (!strlen($Email) || !strlen($Login) || !strlen($Passwd)) {
         $Msg = '<strong>You MUST enter E-Mail / Login / Password.</strong>';
         break;
   }

   $Email = htmlspecialchars(stripslashes(strip_tags($Email)));
   if (!filter_var(trim($Email), FILTER_VALIDATE_EMAIL)) {
         $Msg = '<strong>Invalid e-mail address</strong>';
         break;
   }

   if (strlen($Login)<5) {
         $Msg = '<strong>Login length is not long enough, it requires at least 5 characters</strong>';
         break;
   }

   $CMD="grep '^$Login:' ".$conf->passwd;
   $RET=$conf->System_cmd("$CMD 1>/dev/null"); $conf->error=0;
   if (!$RET) {
         $Msg = '<strong>Sorry, this login is already registered.</strong>';
         break;
   }

   if (strlen($Passwd)<7) {
         $Msg = '<strong>Sorry, your password requires at least 7 characters</strong>';
         break;
   }
   if ($Passwd != $Passwd2) {
         $Msg = '<strong>Password Confirmation failed.</strong>';
         break;
   }

   if ($vercode != $_SESSION["vercode"] OR $_SESSION["vercode"]=='')  {
       $Msg = '<strong>Incorrect verification code.</strong>';
       break;
   }

   #--------------------------
   # Prepare validation
   #--------------------------

   # Delete previous request file
   $conf->System_cmd("rm -f $tmpdir/req_*");

   # Store Login/Password (md5 encoded) into an internal file
   # The filename serve as the validation key
   $passwd_md5=trim(`echo '$Passwd' | /usr/bin/openssl dgst -md5 | cut -d '=' -f2`);
   $valid_key=$conf->genKEY();
   $line1="$Login:$Email:$passwd_md5:N";
   $conf->System_cmd("echo '$line1' > $tmpdir/req_$valid_key");

   # Send an email for asking user confirmation
   $body = <<<EOT
Hi,
We have received a request for an account creation  with '$Login' login for fully 
accessing to the features of BioStatFlow (http://biostatflow.org),
a web application for analyse "OMICS" Data with statistical methods.
This request has been sent with the email address, "$Email", from IP $myip, $date
To confirm that you want to create such an account, please simply click on the link below :

$url?func=confirm&key=$valid_key

Regards,
Admin


EOT;

   $mail = new PHPMailer;
   $mail->SMTPDebug = 0;
   $mail->SMTPAuth = true;                  // Disable SMTP authentication
   $mail->IsSMTP();
   $mail->Host  = $SMTP_Host;
   $mail->Username = $SMTP_User;            // SMTP username
   $mail->Password = $SMTP_Pass;            // SMTP password
   $mail->SMTPSecure = $SMTP_Secure;        // Enable TLS encryption, `ssl` also accepted
   $mail->Port = $SMTP_Port;                // TCP port to connect to
   $mail->setFrom($SMTP_User, $SMTP_Name);
   $mail->AddAddress($Email);

   $mail->Subject = "confirm$sid";
   $mail->Body = $body;

   $error_return = "";
   if ($mail->Send()) {

      $Msg=<<<EOT
<br>
Your request has been received.<br>
An email (To: $Email) has just to be sent for validating this request.<br>
Do it within the day, otherwise it will be erased.<BR><BR>
EOT;
   }
   else {
      $error_return =  $mail->ErrorInfo;
      $Msg=<<<EOT
<br>
Sorry, sending the email has failed!  - $error_return <br>
Please, retry again.
EOT;
}
   echo <<<EOT
$html_header
<fieldset class='x2dbi_popupfield'>
<center>
<span style='color: #0000FF; font-size : 1.8em; '>$Msg</span>
<form><input type=button value="Close" onclick="hide_popupdiv('x2dbi_loadsave')">
</form>
</fieldset>
EOT;
   exit;

} while(0);

#if ($conf->DEBUG) $conf->print_log(sprintf("Msg = %s",$Msq),$conf->tmpdir);

$html_form= <<<EOT
$html_header
<fieldset class='x2dbi_popupfield'>
<form><table cellpadding=10 cellspacing=10>
<tr>
   <td align="right" style='width:25%; font-size : 1.2em;'>&nbsp;E-Mail&nbsp;:&nbsp;</td>
   <td><input ID="PU_email" type=text name="email" value="$Email" size=30>
&nbsp;&nbsp;<img style='cursor:help;vertical-align:middle;' src='$urlroot/img/help.png' onclick="javascript:gethelp('$tutorial','tutorial:register');">
   </td>
</tr>
<tr>
   <td align="right" style='font-size : 1.2em; '>&nbsp;Login&nbsp;:&nbsp;</td>
   <td><input ID="PU_login" type=text name="login" value="$Login" size=20></td>
</tr>
<tr>
<tr>
   <td align="right" style='font-size : 1.2em; '>&nbsp;Password&nbsp;:&nbsp;</td>
   <td><input ID="PU_passwd" type=password name="password" value="" size=20></td>
</tr>
<tr>
   <td nowrap align="right" style='font-size : 1.2em; '>&nbsp;Confirm Password&nbsp;:&nbsp;</td>
   <td><input ID="PU_passwd2" type=password name="password2" value="" size=20></td>
</tr>
<tr>
   <td>Enter Code&nbsp;:&nbsp;<img src="$url?func=captcha" valign="bottom"></td>
   <td><input ID="PU_vercode" type="text" name="vercode" /></td>
</tr>
<tr><td colspan=2><center><input type=button value="OK" onclick="do_sign_in(1)">
<input type=button value="Close" onclick="hide_popupdiv('x2dbi_loadsave')">
</td></tr>
</table>
<span style='color: #FF0000; font-size : 1.2em; '>$Msg</span>
</form>
</fieldset>
EOT;

echo $html_form;

?>