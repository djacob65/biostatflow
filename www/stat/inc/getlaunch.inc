<?php
/* ID getlaunch.inc v1.0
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

include ('libworkflow.inc');
include("nohup_exec.inc");

# Populate some variables
$ds_source      = $conf->ds_source;
$myurl          = $conf->myurl;
$sid            = $conf->sid;
$tmpurl         = $conf->MYURI.'tmp/'.$sid;
$scriptdir      = $conf->scriptdir;
$importtype     = $conf->importtype;
$importfac      = $conf->importfac;
$BSWFLIB        = $conf->BSWFDIR;
$RLIBS          = $conf->RLIBS;
$USE_DT         = $conf->USE_DT;

$WF_allzip      = "all_results.zip";

$WF_save        = isset($_POST['WF_save'])    ? $_POST['WF_save']    : 0;
$WF_launch      = isset($_POST['WF_launch'])  ? $_POST['WF_launch']  : 0;
$WF_viewlst     = isset($_POST['WF_viewlst']) ? $_POST['WF_viewlst'] : 0;
$WF_myds        = isset($_POST['WF_myds'])    ? $_POST['WF_myds']    : 0;
$WF_reload      = isset($_POST['WF_reload'])  ? $_POST['WF_reload']  : 0;
$WF_stop        = isset($_POST['WF_stop'])    ? $_POST['WF_stop']    : 0;                                  
$filename       = isset($_POST['filename'])   ? $_POST['filename']   : '';

$post_wfname    = isset($_POST['wfname'])  ? $_POST['wfname']   : 0;
$wfname         = isset($_GET['wfname'])   ? $_GET['wfname']    : $post_wfname;

$separator      = $conf->separator;
$separator_char = $conf->separator_list[$separator];
$separator_ext  = $conf->separator_ext[$separator];

$img_src = "$urlroot/img/results";
$OutTxt_fontsize = "100%";

#--------------------------------------------#

function do_command ($cmd) {
   global $bswfdir;
   return trim(`$cmd 2>&1 1>$bswfdir/bswf.log; echo \$?`);
}

/*
 * Copy the imported dataset file and the imported association file into the bswf temporary directory
 */
function copy_imported_file() {
    global $querydir,$bswfdir,$sid,$chk_asso_file,$chk_color_file,$chk_matrix_file,$scriptdir,$importtype,$importfac, $separator_char, $separator_ext, $RLIBS, $USE_DT;
    $matrix_file  =  "$querydir/$chk_matrix_file";
    $asso_file    = "$querydir/$chk_asso_file";
    $color_file   = "$querydir/$chk_color_file";
    $RET = 0;
    $fmtscript = "$scriptdir/format_dataset2.R";
    $procdir="$bswfdir/p0";
    do {
       # Copy of the dataset file
       if (is_readable("$matrix_file")) {
          $cmd = "cp $matrix_file $bswfdir/input.dat";
          $RET = do_command ($cmd);
          if ($RET != 0 ) break;
          `echo ".libPaths( c( \"$RLIBS\", .libPaths() ) )" > $procdir/format_dataset.R`;
          `echo "NFAC <- $importfac"   >> $procdir/format_dataset.R`;
          `echo "SEP <- \"$separator_char\"" >> $procdir/format_dataset.R`;
          `echo "OUTMATFILE <- \"data0.$separator_ext\"" >> $procdir/format_dataset.R`;
          `echo "OUTFACFILE <- \"factors0.$separator_ext\"" >> $procdir/format_dataset.R`;
          `echo "USE_DT <- $USE_DT" >> $procdir/format_dataset.R`;
          `cat $fmtscript             >> $procdir/format_dataset.R`;
       }

       # Copy of the association file (optional)
       if (is_readable("$asso_file") and !$RET) {
          $cmd = "cp $asso_file $bswfdir/association.dat";
          $RET = do_command ($cmd);
          if ($RET != 0 ) break;
       }
       # Copy of the color file (optional)
       if (is_readable("$color_file") and !$RET) {
          $cmd = "cp $color_file $bswfdir/colors.dat";
          $RET = do_command ($cmd);
          if ($RET != 0 ) break;
       }
    } while (0);
    if ($RET != 0) return 1;
    else return 0;
}

/*----------------------------------------------
    Get a new instance of the job object within the session
------------------------------------------------*/
$job = new nohup_Exec($tmpdir);

$WF_procrun = 0;
$RET=0;

# Select 
do {

/*----------------------------------------------
    Check Job Status
------------------------------------------------*/
   if ( $job->is_running() ) {
       if ($WF_stop==1)
          $job->kill_job();
       else 
          $WF_procrun=1;
   }

/*----------------------------------------------
    SAVE: Workflow
------------------------------------------------*/
   if ($WF_save==1) {
      write_workflow ($bswfdir);
      break;
   }

/*----------------------------------------------
    LAUNCH: WF_launch=1
------------------------------------------------*/

   if ($WF_launch==1) {

      write_workflow ($bswfdir);
      $dsfile_error = '';
      if (! is_dir("$bswfdir/p0")) $conf->System_cmd("mkdir $bswfdir/p0");
      if (is_file("$bswfdir/$WF_allzip")) unlink("$bswfdir/$WF_allzip");

      $RET=0;
      if ($WF_myds==1000) {

         # BUILD SHELL script
         $CMD="perl ".$conf->perldir."/get_mywf2shell.pl -w $bswfdir -t $separator -s $sid -d $WF_myds";
         if ($conf->DEBUG) $conf->print_log("WF2SHELL: $CMD",$tmpdir);
         $RET = $conf->System_cmd("$CMD 1>$bswfdir/bswf.sh","$bswfdir/mywf2shell.log");

         if ($RET==0) {
            # Imported dataset
            if ($ds_source=='import') {
                $RET = copy_imported_file();
            }

              # Launches the workflow
            if ($RET==0 && is_readable("$bswfdir/input.dat")) {
                # Checks if the dataset file is not empty
                if (filesize("$bswfdir/input.dat")<20) {
                    $RET = "<br>Error while building the dataset.<br>See below the different sources of error:<ul>" .
                           "<li>Your dataset contains no data: please change your filters.</li>" .
                           "<li>OR you are not logged in.</li>" .
                           "<li>OR you don't have the access to this data, even if you are logged in.</li></ul>";
                }
                # If the file is not empty, the workflow is launched
                else {
#--------------------------------------------------------
                    # LAUNCH SHELL script
                    $cmd="cd $bswfdir; sh ./bswf.sh | tee $bswfdir/bswf.log";
                    $WF_procrun=1;
                    $job->submit_job($cmd);
                    if ( ! $job->is_running() ) $WF_procrun=0;
#--------------------------------------------------------
                }
            }
         }
         else $dsfile_error = 'An Error occured when generating the workflow script';
      }
      else {
         $dsname = "p$WF_myds/data$WF_myds.$separator_ext";
         if (is_readable("$bswfdir/$dsname")) {
            # BUILD SHELL script
            $CMD="perl ".$conf->perldir."/get_mywf2shell.pl -w $bswfdir -t $separator -s $sid -d $WF_myds";
            if ($conf->DEBUG) $conf->print_log("WF2SHELL: $CMD",$tmpdir);
            $RET = $conf->System_cmd("$CMD 1>$bswfdir/bswf.sh","$bswfdir/mywf2shell.log");
            if ($RET==0) {
#--------------------------------------------------------
               # LAUNCH SHELL script
               $cmd = "cd $bswfdir; sh ./bswf.sh | tee $bswfdir/bswf.log";
               $WF_procrun=1;
               $job->submit_job($cmd);
               if ( ! $job->is_running() ) $WF_procrun=0;
#--------------------------------------------------------
            }
            else $dsfile_error = "An Error occured when running the workflow script from STEP=$WF_myds";
         }
         else {
            $RET=1;
            $dsfile_error = "File $dsname not found!<br>";
            `echo "File $bswfdir/$dsname not found!" >> $tmpdir/debug`;
         }
      }

      if ($RET && strlen($dsfile_error)==0)
         $dsfile_error = "An Error occured when running the workflow script from STEP=$WF_myds";

   }

/*---------------------------------------
            Running process ? ...
  ---------------------------------------*/
   if ($WF_procrun==1) {
      $msg = sprintf("Running since %3d sec. ....\n",$job->duration());
      $delai_refresh = 5000;
      echo <<<EOT
        <script type="text/javascript">procRun=1;procRefresh=$delai_refresh;</script>
        <table><tr><td><pre>$msg</pre></td><td><!--img src="$urlroot/img/loading.gif" width=15 height=15--></td></tr></table>
EOT;
      $WF_launch=0; $WF_viewlst=1;
   }

/*---------------------------------------
            View OUTPUT List
  ---------------------------------------*/
   if ($WF_launch==1 || $WF_viewlst==1) {

      if ($WF_myds==0) $WF_myds=$conf->wfdsid;

      # No Results
      if ( ! is_readable("$bswfdir/bswf.log")) {
         echo <<<EOT
         <fieldset class="bcolor  x2dbi_bg x2dbi_shadow1">
         <div class="bcolor"><br>&nbsp;&nbsp;<div id="params_liste"><i>No results</i></div><br></div>
         </fieldset>
EOT;
         exit;
      }

      # Allow to export datasets
      if ($conf->EXPORT) {
         echo "<div class='x2dbi_toolbar x2dbi_shadow2'><b>Exports : </b>";
         $dir_handle = @opendir($bswfdir);
         $flist = array();
         while ($dsfile = readdir($dir_handle)) {
            if (preg_match("/^((\d+)_\w+)\.$separator_ext$/",$dsfile, $matches))
               $flist[$matches[2].'_'.$matches[1]] = array($matches[1],$dsfile);
         }
         ksort($flist);
         if (is_readable("$bswfdir/dataset_from_db.$separator_ext"))
            $EXT=strtoupper($separator_ext);
            echo "<a class='x2dbi_toolbar_button_xls' title='Export $EXT results file' href='$myurl?func=dwnld&file=dataset_from_db.$separator_ext'>$EXT</a>";
         if (is_readable("$bswfdir/association.$separator_ext"))
            echo "<a class='x2dbi_toolbar_button_xls' title='Export association file' href='$myurl?func=dwnld&file=association.$separator_ext'>Association</a>";
         foreach ($flist as $val)
            echo "<a class='x2dbi_toolbar_button_xls' title='Export ".$val[0]." results file' href='$myurl?func=dwnld&file=".$val[1]."'>".$val[0]."</a>";
         closedir($dir_handle);
         echo '</div>';
      }
      echo <<<EOT
      <table border=0 align='left'>
      <tr><td valign="top"><img src="$urlroot/img/img_00.gif" width=120 height=2><br>
EOT;
    /*---------------------------------------
      If there is no error in the workflow,
      the list of result files is displayed
    ---------------------------------------*/

      $tab_indx = array();
      $tab_results = array();
      $tab_err = array();

    /*----------------------
        List of result files
    ----------------------*/
      $dir_handle = @opendir($bswfdir);
      while ($entry = readdir($dir_handle)) {
         if (is_dir("$bswfdir/$entry") && preg_match ('/^p(\d+)$/',$entry, $matches)) {
            $procid=$matches[1];
            $err_file=0;
            $tab_indx[]=$procid;
            $files=array();
            $subdir_handle = @opendir("$bswfdir/$entry");
            while ($file = readdir($subdir_handle)) {
               if (is_file("$bswfdir/$entry/$file") && is_readable("$bswfdir/$entry/$file")) {
                  $cond = ($conf->viewRlog==1) ? 1 : (!preg_match ('/\.R\.log/',$file));
                  if  ( $cond && (preg_match ('/\.png$/',$file) || preg_match ('/\.txt$/',$file) || preg_match ('/\.svg$/',$file) ||
                                  preg_match ('/\.html$/',$file) || preg_match ('/\.htm$/',$file) ||preg_match ('/\.R\.log$/',$file) || 
                                  preg_match ('/\.xml$/',$file)) )
                       $files[]=sprintf("%02d_%s",$procid,$file);
                  if (preg_match ('/ERROR\.txt$/',$file)) $err_file=1;
               }
            }
            sort($files);
            closedir($subdir_handle);
            $tab_err[$procid]=$err_file;
            $tab_results[$procid]=$files;
         }
      }

      sort($tab_indx);
      $files_list = "bswf.log ";

      echo '<div id="resul_onglets"><table align="left" width="220px">';

    /*----------------------
      Display the result files tree
    ----------------------*/
      $wflow=trim(`cat $bswfdir/workflow.orig`);
      for ($indx = 0; $indx<count($tab_indx); $indx++) {
         $procid=$tab_indx[$indx];
         $files=$tab_results[$procid];
         $err_file=$tab_err[$procid];
         if (count($files)==0) continue;
         $proclabel="Init";
         $wimg='wplus.png';
         $display='none';
         if ($procid) {
            $proctag=trim(`cat $bswfdir/workflow.select | grep -E "^$procid:" | cut -d'@' -f1 | cut -d':' -f2`);
            $proclabel=$proctag;
            $deffile="$BSWFLIB/$wflow/def/$proctag.def";
            if (is_readable($deffile))
               $proclabel=trim(`cat $deffile | head -1 | tr ';' "\n" | grep 'label' | cut -d'=' -f2`);
            /* If LAUNCH=1 then expand results div */
            $LAUNCH=trim(`cat $bswfdir/workflow.params | grep "^$procid:$proctag@LAUNCH=" | cut -d';' -f1 | cut -d'=' -f2`);
            $cond1=($WF_myds>0 && $WF_myds<1000 && $procid>$WF_myds && $LAUNCH==1);
            $cond2=($WF_myds==1000 && $WF_launch==0);
            if ($cond1 || $cond2) { $wimp='wminus.png'; $display='inline'; }
         }
         $img="$procid".'img';
         $err_color = $err_file ? "style=\"background-color: #D580A0;\"" : '';
         echo <<<EOT
          <tr><td>
          <table width='100%'><tr><td align='left' class="hcolor x2dbi_shadow2" $err_color>
          <strong class="title">
          <img src="$urlroot/img/$wimg" onClick="flipDisplay('catfilep$procid')" id="catfilep$img" class="link">&nbsp;$proclabel
          </strong>
          </td></tr></table>
          <div style="display:$display" id="catfilep$procid"><table align="left">
EOT;
         foreach ($files as $file) {
            if (preg_match('/\.png$/',$file) || preg_match('/\.svg$/',$file) || preg_match('/\.html$/',$file)) 
                $fimg = 'graph2.png';
            elseif (preg_match('/\.txt$/',$file) || preg_match('/\.xml$/',$file))
                $fimg = 'text.png';
            else $fimg = 'log.png';
            $fname = substr($file,0,-4);
            if (preg_match ('/^(\d+)_(.+)$/',$file, $matches)) {
               $procid=intval($matches[1],10);
               $file="p$procid/$matches[2]";
               $files_list .= $file.' ';
               $fname = substr($matches[2],0,-4);
            }
            if (preg_match ('/\.htm$/',$file)) continue;
            # Display a result in the list
            echo <<<EOT
              <tr></td><td><img src="$img_src/$fimg"></td>
              <td>&nbsp;<a class="linkfile" onclick="get_result_processors('$file');">$fname</a></td>
              <td></td></tr>
EOT;
         }
         echo "</table></div></tr>";
      }
      echo <<<EOT
         <tr><td><hr></td></tr>
         <tr><td>
           <table><tr><td><img src="$img_src/text2.png"></td>
           <td>&nbsp;<a class="linkfile" onclick="get_result_processors('bswf.log')">bswf.log</a></td>
           <td></td></tr></table>
         </td></tr>
EOT;

    /*----------------------------------------------------
          Create the shell script that will build the zip file
         ----------------------------------------------------*/
      if (! is_file("$bswfdir/$WF_allzip") && $conf->EXPORT) {
         $CMD_ZIP="zip $WF_allzip $files_list *.$separator_ext";
         `echo "$CMD_ZIP" > $bswfdir/cmd_zip.sh`;
      }
    /*----------------------------------------------------
          Display a link to download the zip file
         ----------------------------------------------------*/
      echo <<<EOT
         <tr><td><hr></td></tr>
         <tr><td><table><tr><td><img src="$img_src/zip.png"></td>
         <td>-&nbsp;All results&nbsp;&nbsp;
         <a href="$myurl?func=dwnldres&file=$WF_allzip"><img alt='Download' title='Download' width='20px' border=0 src="$img_src/download.png"></a>
         </td>
         <td>
<img style='cursor:help;vertical-align:bottom;' src='$urlroot/img/help.png' onclick="javascript:gethelp('$tutorial','tutorial:download');">
         </td>
         </tr></table></td>
         <td width=5px></td>
         </tr>
EOT;

      echo '</table></div></td>';
      closedir($dir_handle);

    /*------------------
       Display log file
     ------------------*/
      echo '<td valign="top">';

    #--IF ERROR---------------------------------------------------------
      if ($RET or $RET!=0) {
         echo "<fieldset class=x2dbi_error><legend class=C1>ERROR!</legend>";
         echo "<br>$dsfile_error<br><br>";
         echo "</fieldset>";
      }
      $divOutProperty="style=\"text-align: left;\"";
      echo "<img src=\"$urlroot/img/img_00.gif\" width=700 height=2><br><div id=\"outputdiv\" $divOutProperty >";
      echo "<pre>".`cat $bswfdir/bswf.log`."</pre>";
      echo '</div></td></tr></table>';

    # Refresh the "Workflow tab" (a select field to choose the dataset to use will appear)
      echo "<script type='text/javascript'>reload_wflist('$wfname','$WF_myds');</script>";

      if ($conf->error) include('errorpopup.inc');

   }

/*----------------------------------------------
    RESULTS: WF_launch=0
------------------------------------------------*/
   if ($WF_launch==0 && $WF_viewlst==0) {

      $imgButtons=''; $jsImgButtons=''; $scroll_opacity=0;
      if (preg_match ('/\.png/',$filename) || preg_match('/\.svg$/',$filename) || preg_match('/_z\.html$/',$filename))
         $jsImgButtons.="o1div_resize();";
      if (preg_match('/_z\.html$/',$filename)) {
          $scroll_opacity=1;
          $jsImgButtons.="document.getElementById('img_png').width=(document.getElementById('o1').style.width.replace('px','')*1);";
          $jsImgButtons.="document.getElementById('img_png').height=(document.getElementById('o1').style.height.replace('px','')*1);";
      }
      if (preg_match ('/\.png/',$filename) || preg_match('/\.svg$/',$filename))
         $jsImgButtons.="setTimeout('slipscroll()',200);"; 

      if (preg_match ('/\.png/',$filename) || preg_match('/\.svg$/',$filename) || preg_match('/_z\.html$/',$filename)) {
         $jsImgButtons.="img_event('imgbZoomL', img_zoom, 1); img_event('imgbZoomR', img_zoom, 0);";
         $jsImgButtons.="img_event('imgbSlipL', img_slip, 0); img_event('imgbSlipR', img_slip, 1);";
         $jsImgButtons.="img_event('imgbScrollL', img_scroll, 0); img_event('imgbScrollR', img_scroll, 1);";
         $imgButtons = <<<EOT
<td width='80px' align='center'>
<table cellpadding=0 cellspacing=0><tr><td>
<div id="imgbZoomL" class="button_block" style="cursor:pointer; opacity:1;"><img src="$urlroot/img/icon-plus-round-128.png" style="width:28px;"></div>
</td><td>
<div id="imgbZoomR" class="button_block" style="cursor:pointer; opacity:1;"><img src="$urlroot/img/icon-minus-round-128.png" style="width:28px;"></div>
</td></tr></table>
</td>
<td width='80px' align='center'>
<table cellpadding=0 cellspacing=0><tr><td>
<div id="imgbSlipL" class="button_block" style="cursor:pointer; opacity:$scroll_opacity;"><img src="$urlroot/img/icon-arrow-left-b-128.png" style="width:28px;"></div>
</td><td>
<div id="imgbSlipR" class="button_block" style="cursor:pointer; opacity:$scroll_opacity;"><img src="$urlroot/img/icon-arrow-right-b-128.png" style="width:28px;"></div>
</td></tr></table>
</td>
<td width='80px' align='center'>
<table cellpadding=0 cellspacing=0><tr><td>
<div id="imgbScrollL" class="button_block" style="cursor:pointer; opacity:$scroll_opacity;"><img src="$urlroot/img/icon-arrow-up-b-128.png" style="width:28px;"></div>
</td><td>
<div id="imgbScrollR" class="button_block" style="cursor:pointer; opacity:$scroll_opacity;"><img src="$urlroot/img/icon-arrow-down-b-128.png" style="width:28px;"></div>
</td></tr></table>
</td>
EOT;
      }

      $dwnloadLink = "";
      if (! preg_match('/\.html$/',$filename))
          $dwnloadLink = "<a href=\"$myurl?func=dwnldres&file=$filename\"><img alt=\"Download\" title=\"Download\" width=\"25px\" border=0 src=\"$img_src/download.png\"></a>";
      else {
          $path_parts = pathinfo($filename);
          $fsvg = $path_parts['dirname'].'/svg/'.$path_parts['filename'].'.svg';
          if (file_exists("$bswfdir/$fsvg"))
             $dwnloadLink = "<a href=\"$myurl?func=dwnldres&file=$fsvg\"><img alt=\"Download\" title=\"Download\" width=\"25px\" border=0 src=\"$img_src/download.png\"></a>";
      }
      if ( preg_match ('/\.png/',$filename) || preg_match('/\.svg$/',$filename) || preg_match('/\.html$/',$filename) )
          $dwnloadLink .= "&nbsp;&nbsp;<a href=\"$tmpurl/bswf/$filename\" target=\"_blank\"><img alt=\"Open in a new Tab\" title=\"Open in a new Tab\" width=\"25px\" border=0 src=\"$img_src/browser.png\"></a>";

      echo <<<EOT
        <table><tr>
            <td width='300px' align='left'><H3>$filename</H3></td>
            $imgButtons
            <td width='300px' align='right'>$dwnloadLink</td>
        </tr></table>
EOT;
      # onresize event
      $jOnresize="";

      # html
      if (preg_match ('/\.html/',$filename)) {
          $filetimestamp = $filename.'?'.time();
          echo "<div id='o1' style='display: block;overflow:auto; font-size:$OutTxt_fontsize' >";
          echo "<iframe id='img_png' name='img_png' style='border-width: 0px;' width='95%' height='100%' border=0 src='$urlroot/../tmp/$sid/bswf/$filetimestamp'>Waiting ...</iframe>";
          echo "</div>";
          file_put_contents("$bswfdir/$filename", implode('', array_map(function($data) {
              return stristr($data,'<head>') ? "<head><link rel=\"stylesheet\" type=\"text/css\" href=\"scrollbar.css\">\n" : $data;
          }, file("$bswfdir/$filename"))));
      }

      # png
      if (preg_match ('/\.png/',$filename)) {
          $img_size = getimagesize("$bswfdir/$filename"); $img_width=$img_size[0]; $img_height=$img_size[1];
          $filetimestamp = $filename.'?'.time();
          $img_width_new = 800;
          $img_height_new = round($img_height*($img_width_new/$img_width),0);
          $img_width_css = "$img_width_new"."px"; $img_height_css = "$img_height_new"."px";
          echo "<div id='o1' style='display: block;overflow:auto;' $jOnresize>";
          echo "<img id='img_png' width='$img_width_new' height='$img_height_new' src='$urlroot/../tmp/$sid/bswf/$filetimestamp'>";
          echo "</div>";
      }

      # svg
      if (preg_match ('/\.svg/',$filename)) {
          $filetimestamp = $filename.'?'.time();
          echo "<div id='o1' style='display: block;overflow:auto;' $jOnresize>";
          echo "<img id='img_png' width='800' height='auto' src='$urlroot/../tmp/$sid/bswf/$filetimestamp'>";
          echo "</div>";
      }

      # text
      if (preg_match ('/\.txt/',$filename)) {
          if (is_file("$bswfdir/$filename".'.htm') ) {
              $filetimestamp = $filename.'.htm?'.time();
              echo "<div id='o1' style='display: block;overflow:auto; font-size:$OutTxt_fontsize' >";
              echo "<iframe id='img_png' name='img_png' style='border-width: 0px;' width='95%' height='100%' border=0 src='$urlroot/../tmp/$sid/bswf/$filetimestamp'>Waiting ...</iframe>";
              echo "</div>";
          } else {
              echo "<div id='o1' style='display: block;overflow:auto; font-size:$OutTxt_fontsize' $jOnresize><pre>".`cat $bswfdir/$filename`."</pre></div>";
          }
      }

      # log / R :  class=\"prettyprint lang-c\" style=\"border: 0px\"
      if (preg_match ('/\.log/',$filename))
          if (preg_match ('/\.R\.log/',$filename))
             echo "<div id='o1' style='display: block;overflow:auto; font-size:$OutTxt_fontsize' $jOnresize><code class=\"prettyprint lang-r\" style=\"border: 0px\"><code>".`cat $bswfdir/$filename`."</code></div>";
          else
             echo "<div id='o1' style='display: block;overflow:auto; font-size:$OutTxt_fontsize' $jOnresize><pre>".`cat $bswfdir/$filename`."</pre></div>";

      # xml
      if (preg_match ('/\.xml/',$filename)) {
          echo "<div id='o1' style='display: block;overflow:auto;' $jOnresize>";
          echo "<pre>".$conf->xmlpp(`cat $bswfdir/$filename`, true)."</pre></div>";
      }

      # Scroll up to top of the output div
      echo "<script type='text/javascript'>document.body.scrollTop = 0; $jsImgButtons</script>";
   }

} while (0);
# End select


?>
