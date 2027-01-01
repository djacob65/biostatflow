<?php
/*
 * getimporteddataset.inc
 * September 1st 2010
 * Laurent Gil - CBiB
 * Displays and manages the "imports dataset" form, at the top of the Query tab.
 * Uses the uploaddataset.inc file to upload the csv files
 */

# Populate some variables
$myurl = $conf->myurl;
$sid   = $conf->sid;

$importtype = $conf->importtype;
$importfac  = $conf->importfac;
$separator  = $conf->separator;

$html_infos = <<<EOT
<b>Example of dataset</b>: <a href="/doc/lib/exe/fetch.php?media=tomato2006_cmpd.csv" target="_blank">Tomato2006.csv</a>
- Two Factors, Sample in rows <br>
Quantification of NMR Buckets from metabolomics profiles of tomato flesh and seeds during fruit development.
Fabien Mounet et al, Metabolomics, 2007 (3).
EOT;


if ($conf->reload_session && $conf->ds_source=='import') {
   $seplabel = $conf->separator_labels[$separator];
   $html_sep = "<input name='separator' type='text' value='$seplabel' readonly>";
   $importlabel = $importtype==1 ? 'samples in rows' : 'samples in columns';
   $html_sel1 = "<input name='importtype' type='text' value='$importlabel' readonly>";
   $html_sel2 = "<input name='importfac' type='text' value='$importfac' readonly>";
   if (is_readable("$querydir/$imp_matrix_file"))
      $html_file1 = "<a href='$urlroot/tmp/$sid/query/$imp_matrix_file' target='_blank'>$imp_matrix_file</a>";
   else
      $html_file1 = "";
   if (is_readable("$querydir/$imp_asso_file"))
      $html_file2 = "<a href='$urlroot/tmp/$sid/query/$imp_asso_file' target='_blank'>$imp_asso_file</a>";
   else
      $html_file2 = "";
   if (is_readable("$bswfdir/$imp_color_file"))
      $html_file3 = "<a href='$urlroot/tmp/$sid/bswf/$imp_color_file' target='_blank'>$imp_color_file</a>";
   else
      $html_file3 = "";
   $html_action = "";
   if (is_readable("$querydir/verif_ds_format.txt")) {
       $html_infos = "<font size=\"+1\">Information about the uploaded dataset</font><br><br>";
       $arr = explode("\n",`cat $querydir/verif_ds_format.txt`);
       $fwarn=0;
       foreach ($arr as $txt) {
           if (preg_match('/(?P<name>\w+):(?P<reste>.+)/',$txt,$res)) {
               if ($res['name']=='Warning') {
                   if ($fwarn==0) { $html .="<BR><font color='#ff0000'>Warnings</font><br>"; $fwarn=1; }
                   $html_infos .= "&nbsp;&nbsp;-&nbsp;".$res['reste'].'<br>';
               }
               else
                   $html_infos .= "<font color='#ff0000'>".$res['name']."</font>:&nbsp;".$res['reste'].'<br>';
           }
       }
       if (is_readable("$querydir/verif_asso_format.txt")) {
          $html_infos .= "<br><br><font size=\"+1\">Information about the uploaded association</font><br><br>";
          $arr = explode("\n",`cat $querydir/verif_asso_format.txt`);
          foreach ($arr as $txt)
          if (preg_match('/(?P<name>\w+):(?P<reste>.+)/',$txt,$res))
              $html_infos .= "<font color='#ff0000'>".$res['name']."</font>:&nbsp;".$res['reste'].'<br>';
       }
       $html_infos .= <<<EOT
         <div style="float: right"><span class="x2dbi_step_b" style="font-size: 150%" onclick="toogle(2);">Next Step
         <img style="vertical-align:middle;" src="$urlroot/img/nstep.png" alt="next step"></span></div>
EOT;
   }
}
else {
   $html_sep = "<select id='separator' name='separator'>";
   foreach ($conf->separator_labels as $key => $value){         
           $selected= $separator==$key ? 'selected' : '';
           $html_sep.= "<option value='$key' $selected>$value</options>";
   }
   $html_sel1 = "<select id='importtype' name='importtype'>";
   $selected= $importtype==1 ? 'selected' : '';
   $html_sel1.= "<option value='1' $selected>samples in rows</options>";
   $selected= $importtype==2 ? 'selected' : '';
   $html_sel1.= "<option value='2' $selected>samples in columns</options>";
   $html_sel1.= "</select>";

   $html_sel2 = "<select id='importfac' name='importfac'>";
   $selected= $importfac==1 ? 'selected' : '';
   $html_sel2.= "<option value='1' $selected>1</options>";
   $selected= $importfac==2 ? 'selected' : '';
   $html_sel2.= "<option value='2' $selected>2</options>";
   $html_sel2.= "</select>";

   $html_file1 = "<input type='file' name='inp_matrixfile' id='inp_matrixfile' size='50' value='#e107'/><span id='f1_status'></span>";
   $html_file2 = "<input type='file' name='inp_assofile' id='inp_assofile' size='50'  /><span id='f2_status'></span>";
   $html_file3 = "<input type='file' name='inp_colorfile' id='inp_colorfile' size='50'  /><span id='f3_status'></span>";

   $html_check = "<input type='checkbox' name='inp_check' value='Y' checked>";

   $html_action = <<<EOT
   <tr>
   <td align='right'>
      <input type='submit' name='action' value='Validate' onclick="javascript:show_overlay(1);">&nbsp;&nbsp;
      <input type='button' value='RESET' onclick="javascript:check_dataset_choice('import')">&nbsp;&nbsp;
   </td>
   <td colspan='2' style='color:#FF0000;padding-left:5px;' id='file_msg'></td>
   </tr>
EOT;
}


$html_form1 = <<<EOT
<table style="width:100%;">
<!-- Matrix file -->
<tr>
   <td style='width:30%;'>&nbsp;Imported data file&nbsp;:&nbsp;</td>
   <td>$html_file1</td>
</tr>
<!-- Association file -->
<tr>
   <td style='width:30%;'>&nbsp;Association&nbsp;file&nbsp;<small>(optional)</small>&nbsp;:&nbsp;</td>
   <td>$html_file2</td>
</tr>
<!-- Color file -->
<tr>
   <td style='width:30%;'>&nbsp;Color&nbsp;file&nbsp;<small>(optional)</small>&nbsp;:&nbsp;</td>
   <td>$html_file3</td>
</tr>
<tr>
   <td style='width:30%;'>&nbsp;Check&nbsp;input&nbsp;data&nbsp;:&nbsp;</td>
   <td>$html_check</td>
</tr>
<tr><td height='5px'></td></tr>
$html_action
<tr><td colspan='3' height='2px'></td></tr>
</table>
EOT;

# HTML code
$html = <<< EOT
<fieldset style='border:0px font-size: 1.2em;' class='BDIV2 x2dbi_bg  x2dbi_shadow1'>
<br><font size="+1">Upload your data table (CSV format with either a semicolon or a comma as separator)</font>
&nbsp;&nbsp;<img style='cursor:help;vertical-align:bottom;' src='$urlroot/img/help.png' onclick="javascript:gethelp('$tutorial','main:dataformat');">
<hr><br>
<form id="uploaddataset" name="uploaddataset" method="post" enctype="multipart/form-data" action="" target="hiddeniframe">
<table style='width:100%;'>
<tr><td height='5px'></td></tr>
<tr><td style='width:30%;'>&nbsp;Study Design - Number of Factors:&nbsp;</td><td>$html_sel2</td></tr>
<tr><td height='5px'></td></tr>
<tr><td style='width:30%;'>&nbsp;Data format:&nbsp;</td><td>$html_sel1</td></tr>
<tr><td style='width:30%;'>&nbsp;Separator&nbsp;</td><td>$html_sep</td></tr>
<tr><td height='10px'></td></tr>
</table>
<div id='importform'>$html_form1</div>
</form>
<!--/fieldset--><br>
<hr><br>
<span id="infods">
$html_infos
</span>
<br><br>

<iframe id="hiddeniframe" name="hiddeniframe" style="display:none;" src="about:blank"></iframe> 
EOT;

echo $html;

?>
