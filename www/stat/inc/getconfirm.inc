<?php
/*
 * getconfim.inc
 * Mars. 2012
 * Daniel Jacob - CBiB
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
$myip     = $conf->get_ip();
$date     = date('r');

$key        = $_GET['key'] ? $_GET['key'] : $_POST['key'];
$PU_login   = $_POST['PU_login'];
$PU_passwd  = $_POST['PU_passwd'];

$ERRORMSG='';

do {
   #--------------------------------------------------
   # Do some check on received data, before confirmation
   #--------------------------------------------------
   $keyfile="$tmpdir/req_$key";
   if (!is_readable($keyfile)) {
      $ERRORMSG="ERROR : The validation key file has not been found.";
      break;
   }
   $lines = $conf->Exec_cmd("cat $keyfile");
   if (!count($lines)>0) {
      $ERRORMSG="ERROR : The validation key file does not contain the right information.";
      break;
   }

   list($login,$email,$md5,$status) = explode(':',$lines[0]);

   if ($status!='N') {
      $ERRORMSG="ERROR : The validation has been already done.";
      break;
   }

   if ($_POST['submit']) {

      if ($PU_login != $login) {
         $ERRORMSG="ERROR : Parameters pass through POST submittion have been altered";
         break;
      }
      $passwd_md5=trim(`echo '$PU_passwd' | openssl dgst -md5 | cut -d '=' -f2`);
      if ($passwd_md5 != $md5) {
         $ERRORMSG="ERROR : Wrong password.";
         break;
      }

      $line1="$login:$email:$md5";
      $passwdfile=$conf->passwd;
      if( $conf->System_cmd("echo '$line1' >> $passwdfile")) {
         $ERRORMSG="ERROR : Something wrong when attempting to update the password file. Please, contact the admin";
         break;
      }

      $conf->System_cmd("echo '$line1:Y' > $tmpdir/req_$key");

      #------------------------
      # Send an email for confirmation success
      #------------------------
      $msg = <<<EOT
Hi,
Your request for an account creation  with $login login
has been confirmed with the email address, $email, $date
Thanks you for for joining the BioStatFlow community (http://biostatflow.org)

Regards,
BioStatFlow team

EOT;

      $mail = new PHPMailer;
      $mail->SMTPDebug = 0;
      $mail->SMTPAuth = true;                  // Enable SMTP authentication
      $mail->IsSMTP();
      $mail->Host  = $SMTP_Host;
      $mail->Username = $SMTP_User;            // SMTP username
      $mail->Password = $SMTP_Pass;            // SMTP password
      $mail->SMTPSecure = $SMTP_Secure;        // Enable TLS encryption, `ssl` also accepted
      $mail->Port = $SMTP_Port;                // TCP port to connect to
      $mail->setFrom($SMTP_User, $SMTP_Name);
      $mail->AddAddress($email);

      $mail->Subject = "Confirmation success of BioStatFlow account creation";;
      $mail->Body = $msg;

      $mail->Send();

      #------------------------
      # Send an email to admin
      #------------------------

      $msg = <<<EOT
A request has been sent and valided by user, with
Date = $date
IP = $myip
session : $sid
email address : "$email"
login : "$login"
MD5 password : $md5
EOT;

      $mail2 = new PHPMailer;
      $mail2->SMTPDebug = 0;
      $mail2->SMTPAuth = true;                  // Enable SMTP authentication
      $mail2->IsSMTP();
      $mail2->Host  = $SMTP_Host;
      $mail2->Username = $SMTP_User;            // SMTP username
      $mail2->Password = $SMTP_Pass;            // SMTP password
      $mail2->SMTPSecure = $SMTP_Secure;        // Enable TLS encryption, `ssl` also accepted
      $mail2->Port = $SMTP_Port;                // TCP port to connect to
      $mail2->setFrom($SMTP_User, $SMTP_Name);
      $mail2->AddAddress($SMTP_Addr);

      $mail2->Subject = "[biostatflow] account validation";
      $mail2->Body = $msg;
      $mail2->Send();

      #------------------------
      # Success
      #------------------------
      echo "<br>Confirmation successed! Thanks you for for joining the BioStatFlow community.";
      exit;
   }

   #------------------------
   # Validation
   #------------------------
   echo <<<EOT
Your request for an account creation for fully accessing 
to the features of <a href="http://biostatflow.org">BioStatFlow</a>,
was done with login = $login, and email "$email".<br><br>
<form method="post" enctype="multipart/form-data" action="#">
<input type="hidden" name="PU_login" value="$login">
<input type="hidden" name="key" value="$key">
Please, reenter your password in order to validate your request :
<input type="password" name="PU_passwd" value="" size=20>
<input type="submit" name="submit" value="submit">
</form><br>
EOT;

   exit;
} while(0);

#------------------------
# Failed
#------------------------
if (is_readable($keyfile)) $conf->System_cmd("rm -f $keyfile");
echo "<br>$ERRORMSG<br><br>Confirmation failed!";

?>