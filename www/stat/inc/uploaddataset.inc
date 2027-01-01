<?php
/*
 * uploaddataset.inc
 * September 7st 2010
 * Laurent Gil - CBiB
 * Manages the submitted "upload dataset" form, at the top of the Query tab.
 */

include("nohup_exec.inc");

# Populate some variables
$RBIN      = $conf->RBIN;
$RLIBS     = $conf->RLIBS;
$scriptdir = $conf->scriptdir;
$USE_DT    = $conf->USE_DT;

# $upload_launch: see config.inc
$verif_run  = 0;

$post_separator   = isset($_POST['separator'])  ? $_POST['separator']   : ';';
$post_importtype  = isset($_POST['importtype']) ? $_POST['importtype']  : 1;
$post_importfac   = isset($_POST['importfac'])  ? $_POST['importfac']   : 1;
$post_upload_stop = isset($_POST['upload_stop'])? $_POST['upload_stop'] : '';
$post_inp_check   = isset($_POST['inp_check'])  ? $_POST['inp_check']   : '';

$separator   = isset($_GET['separator'])   ? $_GET['separator']   : $post_separator;  
$importtype  = isset($_GET['importtype'])  ? $_GET['importtype']  : $post_importtype; 
$importfac   = isset($_GET['importfac'])   ? $_GET['importfac']   : $post_importfac;
$upload_stop = isset($_GET['upload_stop']) ? $_GET['upload_stop'] : $post_upload_stop;
$inp_check   = isset($_GET['inp_check'])   ? $_GET['inp_check']   : $post_inp_check; 

$ERRORMSG = $ERROR_f = $ERROR_m = '';
$f1_status = $f2_status = $f3_status = '';
$separator_char = $conf->separator_list[$separator];
$separator_ext = $conf->separator_ext[$separator];

$ok_statut    = '&nbsp;<img src="'.$urlroot.'/img/ok_small.png" style="vertical-align:middle">';
$error_statut = '&nbsp;<img src="'.$urlroot.'/img/error_small.png" style="vertical-align:middle">';

/*
 * Catch the upload error message 
 */
function catch_upload_error($file_error, $filetype) {
	$ERROR = '';
    switch ($file_error){
            case 1: // UPLOAD_ERR_INI_SIZE   
                   $ERROR="ERROR: The $filetype file is too big !<br>"; 
                   break;   
            case 2: // UPLOAD_ERR_FORM_SIZE   
                   $ERROR="ERROR: The $filetype file is too big for the HTML protocol!<br>";   
                   break;   
            case 3: // UPLOAD_ERR_PARTIAL   
                   $ERROR="ERROR: The $filetype file transfert has been interrupted !<br>";   
                   break;   
            case 4: // UPLOAD_ERR_NO_FILE   
                   $ERROR="ERROR: The $filetype file is empty !<br>";   
                   break;
            case 6: // UPLOAD_ERR_NO_TMP_DIR   
                   $ERROR="ERROR: no temporary directory is specified in the php.ini !<br>";   
                   break;
            case 7: // UPLOAD_ERR_CANT_WRITE   
                   $ERROR="ERROR: writing the $filetype file to disk failed. !<br>";   
                   break;
            case 8: // UPLOAD_ERR_EXTENSION   
                   $ERROR="ERROR:a PHP extension stopped the file upload process !<br>";   
                   break;
            default:
                   $ERROR="ERROR: id ".$file_error.", - type ".$filetype." : see doc<br>";   
    }
    return $ERROR;
}

/*----------------------------------------------
    Get a new instance of the job object within the session
------------------------------------------------*/
$job = new nohup_Exec($tmpdir);

$RET=0;
$upload_launch = isset($upload_launch) ? $upload_launch : 0;
$inp_matrixfile = '';


# Select 
do {

/*----------------------------------------------
   Check Job Status
------------------------------------------------*/
   if ( $job->is_running() ) {
       $verif_run=1;
       if ($upload_stop) {
          $job->kill_job();
          $ERRORMSG="ERROR: UPLOAD HAS BEEN STOPPED";
          $verif_run=0;
          $upload_launch=0;
       }
       break;
   }

   if ($upload_stop) break;

/*----------------------------------------------
   Get the uploaded data and submit the data verification process
------------------------------------------------*/
   if ($upload_launch==1 && $verif_run==0) {

      #--------------------------#
      # Matrix file              #
      #--------------------------#
      if ($_FILES['inp_matrixfile']) {
         # Checks the file upload errors
         if ($_FILES['inp_matrixfile']['error'])
             $ERRORMSG.=catch_upload_error($_FILES['inp_matrixfile']['error'], 'matrix');
         
         if (!$ERRORMSG) {
         
              #### Matrix ####
             $inp_matrixfile = $_FILES['inp_matrixfile']['name'];
             $targetpath = "$querydir/$imp_matrix_file";
             $usr_filename = "$querydir/".$conf->usr_filename;
             # Checks the extension file

             preg_match('/\.(?P<ext>[a-zA-Z]+)$/',$inp_matrixfile, $matches);
             if ( ! array_key_exists('ext',$matches) || ! in_array($matches['ext'],array("txt","csv","tsv")) ) {
                 $ERROR_m="ERROR: The file format of the matrix file has an invalid extension! (".$matches['ext'].") <br>";
             }

             # Uploads the factors file
             elseif (!move_uploaded_file($_FILES['inp_matrixfile']['tmp_name'], $targetpath)) {
                 $ERROR_m="ERROR: Matrix file upload failed !";
                }
                # Displays status
                if (!$ERROR_m) {
                    $f1_status = $ok_statut; 
                }
                else $f1_status = $error_statut;
                $ERRORMSG .= $ERROR_m;
         }
      }
      # Files missing
      else {
          if ($importtype=='matrix') {
              $ERRORMSG="ERROR: Please, upload a matrix file, with a right format.<br>";
              $f1_status = $error_statut;
          }
      }
   
      #------------------#
      # Association file #
      #------------------#       
      if ($_FILES['inp_assofile']['name']) {
          # Checks the file upload errors
          if ($_FILES['inp_assofile']['error']) { 
              $ERRORMSG.=catch_upload_error($_FILES['inp_assofile']['error'], 'association');
              $RET=1;
          } 
          # No error during the transfert
          else {
              $inp_assofile = $_FILES['inp_assofile']['name'];
              $targetpath = "$querydir/$imp_asso_file";
              $asso_filename = "$querydir/".$conf->asso_filename;
              $error_asso = 0;
              if ($ERRORMSG) $ERRORMSG .= '<br>';

              # Checks the extension file
              preg_match('/\.(?P<ext>[a-zA-Z]+)$/',$inp_assofile, $matches);
              if ( ! array_key_exists('ext',$matches) || ! in_array($matches['ext'],array("txt","csv","tsv")) ) {
                  $ERRORMSG.="ERROR: The file format of the association file is invalid!<br>";
                  $error_asso = 1;
              }
              # Uploads the association file
              elseif ($_FILES['inp_assofile']['tmp_name'] && !$ERRORMSG) {
                  if (!move_uploaded_file($_FILES['inp_assofile']['tmp_name'], $targetpath)) {
                      $ERRORMSG.="ERROR: Association file upload failed !<br>";
                      $error_asso = 1;
                  }
              }
              # Displays status
              if (!$error_asso) {
                   $f2_status = $ok_statut;
              }
              else 
                   $f2_status = $error_statut;
          }
      }

      #------------------#
      # Color file #
      #------------------#       
      if ($_FILES['inp_colorfile']['name']) {
          # Checks the file upload errors
          if ($_FILES['inp_colorfile']['error']) { 
              $ERRORMSG.=catch_upload_error($_FILES['inp_colorfile']['error'], 'association');
              $RET=1;
          } 
          # No error during the transfert
          else {
              $inp_colorfile = $_FILES['inp_colorfile']['name'];
              $targetpath = "$querydir/$imp_color_file";
              $color_filename = "$querydir/".$conf->color_filename;
              $error_asso = 0;
              if ($ERRORMSG) $ERRORMSG .= '<br>';

              # Checks the extension file
              preg_match('/\.(?P<ext>[a-zA-Z]+)$/',$inp_colorfile, $matches);
              if ( ! array_key_exists('ext',$matches) || ! in_array($matches['ext'],array("txt","csv","tsv")) ) {
                  $ERRORMSG.="ERROR: The file format of the color file is invalid!<br>";
                  $error_asso = 1;
              }
              # Uploads the association file
              elseif ($_FILES['inp_colorfile']['tmp_name'] && !$ERRORMSG) {
                  if (!move_uploaded_file($_FILES['inp_colorfile']['tmp_name'], $targetpath)) {
                      $ERRORMSG.="ERROR: Color file upload failed !<br>";
                      $error_asso = 1;
                  }
              }
              # Displays status
              if (!$error_asso) {
                   $f3_status = $ok_statut;
              }
              else 
                   $f3_status = $error_statut;
          }
      }

      if ($ERRORMSG) break;

      # Verify the format of the dataset file
      $verif_script_name="verif_ds_format.R";
      $fmtscript = "$scriptdir/$verif_script_name";
      $procdir="$querydir/";
      $inp_matrixfile_cleanedname = $conf->wd_remove_accents($inp_matrixfile);
      `echo "$inp_matrixfile" > $usr_filename`;
      `echo ".libPaths( c( \"$RLIBS\", .libPaths() ) )" > $procdir/$verif_script_name`;
      `echo "INPUTFILE <- \"$imp_matrix_file\"" >> $procdir/$verif_script_name`;
      `echo "OUTFILE <- \"$chk_matrix_file\"" >> $procdir/$verif_script_name`;
      `echo "FILENAME <- \"$inp_matrixfile_cleanedname\""   >> $procdir/$verif_script_name`;
      `echo "NFAC <- $importfac"  >> $procdir/$verif_script_name`;
      `echo "TYPE <- $importtype" >> $procdir/$verif_script_name`;
      `echo "SEP <- \"$separator_char\"" >> $procdir/$verif_script_name`;
      `echo "CHECK <- \"$inp_check\"" >> $procdir/$verif_script_name`;
      `echo "USE_DT <- $USE_DT" >> $procdir/$verif_script_name`;
      `cat $fmtscript             >> $procdir/$verif_script_name`;
      $CMD  = "export OMP_NUM_THREADS=4\n";
      $CMD .= "cd $procdir; $RBIN --vanilla  $verif_script_name | tee verif_ds_format.txt\n";
      # Verify the format of the association file
      if (is_readable("$querydir/$imp_asso_file")) {
           $verif_script_name="verif_asso_format.R";
           `echo "$inp_assofile" > $asso_filename`;
           `echo ".libPaths( c( \"$RLIBS\", .libPaths() ) )" > $procdir/$verif_script_name`;
           `echo "INPUTFILE <- \"$imp_asso_file\"" >> $procdir/$verif_script_name`;
           `echo "OUTFILE <- \"$chk_asso_file\"" >> $procdir/$verif_script_name`;
           `echo "FILENAME <- \"$inp_assofile\""   >> $procdir/$verif_script_name`;
           `echo "SEP <- \"$separator_char\"" >> $procdir/$verif_script_name`;
           $fmtscript = "$scriptdir/$verif_script_name";
           `cat $fmtscript >> $procdir/$verif_script_name`;
           $CMD .= "cd $procdir; $RBIN --vanilla  $verif_script_name | grep -v -E '^(>|\+)' | tee verif_asso_format.txt\n";
      }
      # Verify the format of the color file
      if (is_readable("$querydir/$imp_color_file")) {
           $verif_script_name="verif_color_format.R";
           `echo "$inp_colorfile" > $color_filename`;
           `echo ".libPaths( c( \"$RLIBS\", .libPaths() ) )" > $procdir/$verif_script_name`;
           `echo "INPUTFILE <- \"$imp_color_file\"" >> $procdir/$verif_script_name`;
           `echo "OUTFILE <- \"$chk_color_file\"" >> $procdir/$verif_script_name`;
           `echo "FILENAME <- '$inp_colorfile'"   >> $procdir/$verif_script_name`;
           `echo "SEP <- \"$separator_char\"" >> $procdir/$verif_script_name`;
           $fmtscript = "$scriptdir/$verif_script_name";
           `cat $fmtscript >> $procdir/$verif_script_name`;
           $CMD .= "cd $procdir; $RBIN --vanilla  $verif_script_name | grep -v -E '^(>|\+)' | tee verif_color_format.txt\n";
      }
      $verif_run=1;
      $job->delai=0;
      $job->submit_job($CMD);
      if ($conf->DEBUG) $conf->print_log("$CMD",$tmpdir);
      echo <<<EOT
      <script type="text/javascript">window.parent.refresh_upload('','','');window.parent.procRun=1;window.parent.upload_batch();</script>
EOT;
      break;
   }

/*----------------------------------------------
   Parse the verification process output files
------------------------------------------------*/
   if ($verif_run==0) {

       # Check outputs
       $html_esc = '';
       if ($conf->DEBUG) $conf->print_log("UPLOAD DATASETS: $inp_matrixfile OK",$tmpdir);
       if ($conf->DEBUG) $conf->print_log(sprintf("TYPE =  %d",$importtype),$tmpdir);
       if ($conf->DEBUG) $conf->print_log(sprintf("NFAC =  %d",$importfac),$tmpdir);
       if ($conf->DEBUG) $conf->print_log(sprintf("SEP =  %d",$separator),$tmpdir);
       $conf->importtype=$importtype;
       $conf->importfac=$importfac;
       $conf->separator=$separator;
       $conf->save_session();
       $procdir="$querydir/";
       $ERRORMSG = '';
       if (is_readable("$procdir/verif_ds_format.txt")) {
          $html_esc = "<font size=\"+1\">Information about the uploaded dataset</font><br><br>";
          $arr = explode("\n",`cat $procdir/verif_ds_format.txt`);
          $html='';
          $fwarn=0; $ferr=0;
          foreach ($arr as $txt) {
             if (preg_match('/(?P<name>\w+):(?P<reste>.+)/',$txt,$res)) {
               if ($res['name']=='Warning') {
                   if ($fwarn==0) { $html .="<BR><font color='#ff0000'>Warnings</font><br>"; $fwarn=1; }
                   $html .= "&nbsp;&nbsp;-&nbsp;".$res['reste'].'<br>';
               }
               elseif ($res['name']=='ERROR') {
                   if ($ferr==0) { $html .="<BR><font color='#ff0000'>ERROR</font><br>"; $ferr=1; }
                   $html .= "&nbsp;&nbsp;-&nbsp;".$res['reste'].'<br>';
                   $ERRORMSG='ERROR WHILE CHECKING 1';
                   $f1_status = $error_statut;
               }
               else
                   $html .= "<font color='#ff0000'>".$res['name']."</font>:&nbsp;".$res['reste'].'<br>';
             }
          }
          $html_esc .= $html;
       }

       # Check if verification process failed to save the resulting file
       $chk_matrix_file=$conf->chk_matrix_file;
       if ( ! is_readable("$querydir/$chk_matrix_file") ) {
              $ERRORMSG='ERROR WHILE CHECKING 2';
       }

       if ($ERRORMSG)
           $f1_status = $error_statut;
       else 
           $f1_status = $ok_statut; 

       if (is_readable("$procdir/verif_asso_format.txt")) {
          $html_esc .= "<br><br><font size=\"+1\">Information about the uploaded association</font><br><br>";
          $arr = explode("\n",`cat $procdir/verif_asso_format.txt`);
          $html='';
          foreach ($arr as $txt)
          if (preg_match('/(?P<name>\w+):(?P<reste>.+)/',$txt,$res))
              $html .= "<font color='#ff0000'>".$res['name']."</font>:&nbsp;".$res['reste'].'<br>';
          $html_esc .= $html;
       }

       if (is_readable("$procdir/verif_color_format.txt")) {
          $html_esc .= "<br><br><font size=\"+1\">Information about the uploaded colors</font><br><br>";
          $arr = explode("\n",`cat $procdir/verif_color_format.txt`);
          $html='';
          foreach ($arr as $txt)
          if (preg_match('/(?P<name>\w+):(?P<reste>.+)/',$txt,$res))
              $html .= "<font color='#ff0000'>".$res['name']."</font>:&nbsp;".$res['reste'].'<br>';
          $html_esc .= $html;
       }

   }

} while (0);
# End select

if ($verif_run==1) {

   if ($upload_launch==0) {
      $txt = `cat $querydir/verif_ds_format.log`;
      $msg = sprintf("Running since %3d sec. ....\n",$job->duration());

      echo <<<EOT
      <script type="text/javascript">procRun=$verif_run;show_elem('bUploadStop');</script>
      <pre>$msg</pre>
      <pre>$txt</pre>
EOT;
   }
}

else {

   if ($upload_launch==1&& $ERRORMSG) {
      if ($conf->DEBUG) $conf->print_log("UPLOAD DATASETS: BAD",$tmpdir);
      # Error Management
      $conf->ERRORMSG=$ERRORMSG;
      $conf->error=1;
      echo <<<EOT
      <script type="text/javascript">
         window.parent.refresh_upload('$ERRORMSG','$f1_status','$f2_status');
         window.parent.document.getElementById('infods').innerHTML='$html_esc';
         window.parent.hide_overlay();
      </script>
EOT;
   }
   if ($upload_launch==0) {
      if (!$ERRORMSG) {
         $html_next = <<<EOT
         <div style="float: right"><span class="x2dbi_step_b" style="font-size: 150%" onclick="toogle(2);">Next Step
         <img style="vertical-align:middle;" src="$urlroot/img/nstep.png" alt="next step"></span></div>
EOT;
         $html_esc .= $html_next;
      }
      echo <<<EOT
      <script type="text/javascript">procRun=0;procStop=0;refresh_upload('$ERRORMSG','$f1_status','$f2_status');hide_overlay();</script>
      $html_esc
EOT;
   }
}

?>
