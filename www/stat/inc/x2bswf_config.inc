<?php
/* ID x2bswf_config.inc v1.0
 * Copyright (C) 2011 INRA - DJ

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
include_once('Set_Config.inc');

class x2bswf_config extends Set_Config {

   /*
       X2BSWF Configuration module

       # Usage Template :
       $conf = new x2bswf_config(array('-conf'=>"conf/x2bswf.conf",'-global'=>FALSE));

    */

   var $SESSION_FILE     = "sessparms";
   var $PUB_SESSION_FILE = "pubparms";

   var $typefilters      = array ( 0=>'exact match', 1=>'like',  2=>'between', 3=>'in set - numeric',
                                   4=>'in set - character', 5=>'greater than', 6=>'less than' );
   var $typefilters_xml  = array ( 0=>'attribut', 1=>'like', 2=>'interval', 3=>'set', 4=>'setlike', 5=>'greater', 6=>'less' );
   var $typefneg         = array ( 0=>'--', 1=>'NOT' );

   var $separator_list   = array ( 1=>"\t",  2=>',',   3=>';' );
   var $separator_ext    = array ( 1=>'tsv', 2=>'csv', 3=>'csv' );
   var $separator_labels = array ( 1=>'Tab character', 2=>'Comma (,)', 3=>'Semicolon (;)' );

   var $txt2html_default = 'txt2html.pl';    # Perl script for converting data in HTML
   var $xml2txt          = 'xml2txt.pl';     # XML parser
   var $css_default      = 'x2bswf.css';     # CSS by default

   # The uploaded/checked files names
   var $imp_matrix_file  = "imported_matrix_file";
   var $imp_asso_file    = "imported_association_file";
   var $imp_color_file   = "imported_color_file";
   var $chk_matrix_file  = "checked_matrix_file";
   var $chk_asso_file    = "checked_association_file";
   var $chk_color_file   = "checked_color_file";
   var $usr_filename     = "user_filename";
   var $asso_filename    = "asso_filename";
   var $color_filename   = "color_filename";

   # GUI parameters (see conf/x2bswf.conf)
   var $onlycore=0;           # Display left frame (0) or not (1)
   var $onlyresults=0;        # Display only results (implies onlycore=1 & reload_session=1)
   var $viewRlog=1;           # allow to view the R file
   var $EXPORT=1;             # allow to export dataset
   var $DEBUG = 1;            # DEBUG flag

   # SESSION parameters
   var $sid=0;                # temporary session id
   var $new_session=0;        # This is a new session
   var $reload_session=0;     # the session has been reload from the persitent workspace
   var $need_to_restore=0;    # boolean: Need to restore session from the persistent workspace ?
   var $need_to_reload=0;     # boolean: Need to reload page ?
   var $tracing_ok=0;         # boolean: tracing activation

   # Persistent Session
   var $sessid='';            # Persistent Session id
   var $from_userspace=0;     # Temporary(1) or Persistent(0) workspace
   var $need_to_copy=0;       # Need to copy files from Persistent to Temporary workspace
   var $new_session_b  = 0;   # display 'New session' button or not
   var $save_session_b = 1;   # display 'Save session' button or not

   # Dataset source
   var $filter_cond=";0;0;";  # by default, no filter. May be specified in the x2bswf.conf file
   var $ds_source='import';   # build or import
   var $importtype=1;         # 1 (rows) or 2 (cols)
   var $importfac=1;          # Number of factor: 1 or 2
   var $separator=1;          # data input separator

   # Workflow
   var $wfdsid=1000;          # Proceed analysis from the query step, otherwise from the n-th step (1,2,...)

   # Array of variables to be saved / restored within the session (both temporary and persistent)
   var $list_vars = array( 'sid' , 'sessid', 'need_to_copy', 'importtype', 'separator', 'importfac', 'wfdsid',
                           'reload_session', 'auth_session', 'ulogin', 'xlp_encoded' );

   # Array of variables to be restored within the session (both temporary and persistent) with the public access
   var $pub_labels = array( 'Hide the left panel', 'Display Results tab only', 'Can view R code', 'Can export all results' );
   var $pub_vars   = array( 'onlycore', 'onlyresults', 'viewRlog', 'EXPORT' );
   var $pub_values = array();

   # Use R Data.table package for I/O Disk
   var $use_DT=0;

/********************************************************
* Init. Method / Constructor
********************************************************/
    function __construct($input) { $this->x2bswf_config($input); } # PHP 5.3-compliant

    # Init. Vars.
    function x2bswf_init_vars() {
        # APACHE version
        $this->APACHE2  = preg_match('/Apache.+1.3/',$_SERVER["SERVER_SOFTWARE"]) ? 0 : 1;

        # SERVER Root Pathways (directory & URL)
        # They can be forced with other values defined in the query/conf/x2bswf.conf
        $this->MYURI    = $this->URLBASE.dirname($_SERVER['SCRIPT_NAME']);
        $this->MYDIR    = dirname($_SERVER['SCRIPT_FILENAME']);

        # SERVER Pathways (directory & URL)
        $this->BSWFDIR   = $this->BSWFLIB ? $this->BSWFLIB : $this->MYDIR.'/bswf';
        $this->sessdir   = $this->SESSLIB ? $this->SESSLIB : $this->MYDIR.'/sessions';
        $this->mypath    = $this->MYDIR.'/stat';
        $this->logdir    = $this->MYDIR.'/log';
        $this->tracing   = $this->logdir.'/tracing';

        $this->perldir   = $this->mypath.'/perl';
        $this->tmproot   = '/var/www/html/tmp';
        $this->scriptdir = $this->mypath.'/scripts';

        $this->urlroot   = $this->MYURI.'stat';
        $this->myurl     = $this->MYURI.'session';

        $this->passwd    = $this->sessdir.'/conf/x2bswf.md5';
        $this->admin     = 'admin';
        $this->sessdescr = 'description';

        # Indicates if user is allowed to save session or not
        $this->save_session_b = $this->SAVE_SESSION;

        # Authentification
        if (!$this->USER_MGT && $this->SAVE_SESSION) {
            $this->auth_session=1;
            $this->auth_session_check=1;
        }
    }

/********************************************************
* x2bswf__config
********************************************************/
    function x2bswf_config($input) {

        # Get parameters from Configuration file (conf/x2bswf.conf)
        parent::Set_Config($input);

        # Init. Vars.
        $this->x2bswf_init_vars();

        # If Perl script for converting data in HTML is not configured into conf/x2bswf.conf
        # take the default one
        if (!$this->txt2html) $this->txt2html=$this->txt2html_default;

        # CSS given by URL params
        if ( isset($_GET['CSS']) && is_readable($this->mypath.'/css/x2bswf_'.trim($_GET['CSS']).'.css'))
            $this->CSS = 'x2bswf_'.trim($_GET['CSS']).'.css';

        # If CSS script is not configured into conf/x2bswf.conf
        # take the default one
        if (!$this->CSS) $this->CSS=$this->css_default;

        # Error Management
        $this->ERRORMSG='';
        $this->error=0;

        # Init the public access
        foreach ($this->pub_vars as $var)
             if (property_exists($this,$var)) $this->pub_values[$var] = $this->$var;

        # Is Need to Restore ?
        if ($this->is_need_to_restore()) $this->restore_session();

        # Get PATH_INFO informations
        $this->parse_PATH_INFO();

        # Come from which method (GET/POST) ?
        $this->http_method = $_SERVER["REQUEST_METHOD"] ;

        $this->server = isset($_SERVER["HTTP_X_FORWARDED_SERVER"]) ? $_SERVER["HTTP_X_FORWARDED_SERVER"] : $_SERVER["SERVER_NAME"] ;

        # Init a new SESSION if needed
        if ($this->new_session) $this->set_new_session();

        # if Persistent Session workspace need to be copied ?
        if ($this->need_to_copy) $this->restore_workspace();

        # AJAX Function Call
        $this->func = isset($_REQUEST['func']) ? $_REQUEST['func'] : '';

        # Check onlycore status
        if ($this->onlycore==0) $this->new_session_b=1;

        # Check onlyresults status
        if ($this->onlyresults==1) {
           if ($this->reload_session)
               $this->onlycore=1;
           else
               $this->onlyresults=0;
        }

        # Tracing
        if ($this->tracing_ok) $this->Tracing();

        if ($this->DEBUG) {
            $this->print_log(sprintf("%s %s",$this->http_method,$_SERVER["REQUEST_URI"]),$this->tmpdir);
            $this->print_log(sprintf("SESS ID = %s",$this->sessid),$this->tmpdir);
            #$this->print_log(sprintf("SID = %s",$this->sid),$this->tmpdir);
            #$this->print_log(sprintf("SESSDIR = %s",$this->sessdir),$this->tmpdir);
            if ($this->func) $this->print_log(sprintf("func = %s",$this->func),$this->tmpdir);
            if ($this->ulogin) $this->print_log(sprintf("User='%s'",$this->ulogin),$this->tmpdir);
            #if ($this->xlp_encoded) $this->print_log(sprintf("xlp_encoded='%s'",$this->xlp_encoded),$this->tmpdir);
            $other_vars = array( 'importfac', 'separator', 'reload_session', 'auth_session', 'auth_session_check' );
            foreach ($other_vars as $variable)
               $this->print_log(sprintf("$variable = %d",$this->$variable),$this->tmpdir);
        }

        # Redirect (reload) if needed
        if (!$this->onlyresults && $this->need_to_reload) { $this->save_session(); $this->redirect(); }

    }

/********************************************************
* is_need_to_restore
********************************************************/
    # Is Need to Restore ?
    function is_need_to_restore() {
         do {
            # No PATH_INFO : stop here
            if (!$this->APACHE2 || ! $_SERVER['PATH_INFO']) break;

            # Retrieve options within the URL
            $options = explode("/",$_SERVER['PATH_INFO']);
            array_shift($options);

            # First option => SID
            $sid = array_shift($options);

            # is SID encoding a temporary session ?
            if (preg_match("/^[0-9a-z]+$/",$sid) && strlen($sid)>30) {
               if ($this->session_exists($sid)) {
                   $this->sid=$sid;
                   $sid = array_shift($options);
                   if (isset($sid) && preg_match("/^SESS_(\w+)$/",$sid, $matches) ) {
                      $this->sessid=''; $this->from_userspace=0;
                      $this->restore_session();
                      $this->sessid=$matches[1]; $this->from_userspace=1;
                   }
               }
               break;
            }
            # is SID encoding a persistent session ?
            elseif (preg_match("/^SESS_(\w+)$/",$sid, $matches) ) {
               $this->sid=0;
               $this->sessid=$matches[1];
               if (is_dir($this->sessdir.'/'.$this->sessid)) {
                   $this->from_userspace=1;
                   $this->sid=1;
               }
               else
                   $this->sessid='';
            }

         } while (0);

         return $this->sid;
    }

/********************************************************
* is_need_to_reload
********************************************************/
    # Is Need to Restore ?
    function is_need_to_reload($sid) {
         $retval=0;
         do {
            if ($this->reload_session==1) { $retval=1; break; }
            $querydir = $this->tmproot."/$sid/query/";
            $bswfdir  = $this->tmproot."/$sid/bswf/";
            if (! is_dir("$bswfdir") || ! is_dir("$querydir") ) break;
            $chk_matrix_file=$this->chk_matrix_file;
            if ( ! is_readable("$querydir/$chk_matrix_file") ) break;
            $retval=1;
         } while(0);
         return $retval;
    }

/********************************************************
* parse_PATH_INFO
********************************************************/
    # Options come from PATH_INFO
    function parse_PATH_INFO() {
         do {

            # No PATH_INFO : stop here
            if (!$this->APACHE2 || ! $_SERVER['PATH_INFO']) {
                $this->new_session=1;
                break;
            }

            # Retrieve options within the URL
            $options = explode("/",$_SERVER['PATH_INFO']);

            # First option => SID
            array_shift($options);
            $sid = array_shift($options);

            # SID is encoding a temporary session
            if (preg_match("/^[0-9a-z]+$/",$sid) && strlen($sid)>30) {
               if ($this->session_exists($sid)==0)
                   $this->create=1;
               elseif ($this->is_need_to_reload($sid)==1)
                   $this->reload_session=1;
            }
            # New temporary session
            # Do not take into account the SESS parameter, for already done in a previous step.
            elseif (preg_match('/^SESS_(\w+)$/',$sid, $matches) ) {
               if ($matches[1] == 'create') { $this->new_session=1; $this->sessid=$this->genID(); }
               elseif (!is_dir($this->sessdir.'/'.$matches[1]))
                   $this->new=1;
            }
            else {
               array_push($options,$sid);
               $this->new_session=1;
            }

            # Get other URL parameters
            foreach ($options as $opt) {
               if ( preg_match('/^no(\w+)$/',$opt, $matches) )
                  $this->$matches[1] = 0;
               else
                  $this->$opt=1;
            }

            # Init a new temporary Session if needed
            if ($this->create) { $this->new_session=1; $this->sessid=$this->genID(); unset($this->create); }

            # 'new' is a shortcut for 'new_session'
            if ($this->new) { $this->new_session=1; $this->sessid=''; unset($this->new); }

            # 'newdb' : change DB only if a persistant session already exists
            if (strlen($this->sessid) && $this->newdb) { $this->new_session=1; unset($this->newdb); }

         } while(0);
    }

/********************************************************
* set_new_session
********************************************************/
    # New/Change SESSION
    function set_new_session() {
         $old_sid=$this->sid;

         # New Session : new
         $this->x2bswf_init_vars();
         $this->sid=$sid=$this->genKEY();
         $this->urldir=$this->urlroot.'/tmp/'.$this->sid;
         $this->tmpdir=$tmpdir=$this->tmproot.'/'.$this->sid;
         $this->myurl .= '/'.$this->sid;
         if(!is_dir($tmpdir)) `mkdir $tmpdir`;
         if(!is_dir("$tmpdir/query")) `mkdir $tmpdir/query`;
         if(!is_dir("$tmpdir/bswf"))  `mkdir $tmpdir/bswf`;
         $this->querydir="$tmpdir/query";
         $this->bswfdir="$tmpdir/bswf";

         # Get previous 'services_cached'
         $old_tmpdir=$this->tmproot."/$old_sid";
         if (is_file("$old_tmpdir/services_cached"))
             `cp $old_tmpdir/services_cached $tmpdir/services_cached`;

         # do the household !
         #if (is_dir("$old_tmpdir")) `rm -rf $old_tmpdir`;

         $this->new_session=0;
         $this->reload_session=0;
         $this->save_session();
         $this->need_to_reload=1;
    }

/********************************************************
* session_file
********************************************************/
    # get SESSION FILENAME
    function session_file($sid='') {
        $sessid = isset($sid) && strlen($sid) ? $sid : $this->sid;
        return $this->tmproot."/$sessid/".$this->SESSION_FILE;
    }

/********************************************************
* session_exists
********************************************************/
    # Is SESSION FILENAME exists ?
    function session_exists($sid) {
        return is_readable($this->session_file($sid)) ? 1 : 0 ;
    }

/********************************************************
* save_session
********************************************************/
    # Save SESSION into the SESSION_FILE
    function save_session($flg=0) {

        $arr_obj = array();
        foreach ($this->list_vars as $var) $arr_obj[$var] = $this->$var;
        # Saving with 'need_to_copy=1' if flg=1, i.e. a persistent session
        $arr_obj['need_to_copy'] = ($flg==1) ? 1 : 0;
        $obj = (Object) $arr_obj;
        $this->save_serialize_object($this->session_file(),$this->mySerialize_object($obj));
        $this->save_pub_access();
    }

/********************************************************
* save_Public privileges
********************************************************/
    # Save Public privileges into the PUB_SESSION_FILE
    function save_pub_access() {
        $obj = (Object) $this->pub_values;
        $this->save_serialize_object($this->tmpdir.'/'.$this->PUB_SESSION_FILE,$this->mySerialize_object($obj));
    }

/********************************************************
* restore_session
********************************************************/
    # Restore SESSION from the SESSION_FILE
    function restore_session() {
        $sid=$this->sid;
        $sessid=$this->sessid;
        $flg=$this->from_userspace;

        # Try to restore a persistent/temporary session
        if ($flg)
           $session_file = $this->sessdir."/$sessid/".$this->SESSION_FILE;
        else
           $session_file = $this->session_file();
        $auth_svg = array( $this->auth_session, $this->ulogin, $this->xlp_encoded);
        $obj = trim(`cat $session_file`);
        $self=$this->myUnserialize_object($obj);
        foreach ($this->list_vars as $var)
           if (property_exists($self,$var)) $this->$var=$self->$var;
        $this->from_userspace=0;
        # compliant with previous version (2.7.7)
        if (! property_exists($self,'separator') || ( property_exists($self,'separator') && $self->separator == ';') ) $this->separator=3;

        # Check if right access
        if ($auth_svg[1] != $this->admin) {
           if (strlen($sessid) && (!$auth_svg[0] || $auth_svg[1]!=$this->ulogin || $auth_svg[2]!=$this->xlp_encoded) )
              $this->reset_auth(1);
        }
        $this->auth_session_check=$this->auth_session;

        $pub_file='';
        if ($flg) {
           $this->reload_session = 1;
           $this->sessid=$sessid;
           $pub_file = $this->sessdir."/$sessid/".$this->PUB_SESSION_FILE;
        }

        if (preg_match("/^[0-9a-z]+$/",$sid) && strlen($sid)>30) {
           $this->sid=$sid;
           $this->myurl=$this->MYURI.'/session/'.$this->sid;
           $this->urldir=$this->urlroot.'/tmp/'.$this->sid;
           $this->tmpdir=$tmpdir=$this->tmproot.'/'.$this->sid;
           $this->querydir="$tmpdir/query";
           $this->bswfdir="$tmpdir/bswf";
           $pub_file = $this->tmpdir.'/'.$this->PUB_SESSION_FILE;
        }

        # Restore Public GUI parameters by default
        $this->restore_pub_access($pub_file);
    }

/********************************************************
* Restore_Public privileges
********************************************************/
    # Restore Public privileges from the PUB_SESSION_FILE
    function restore_pub_access($pub_file) {
        if (strlen($pub_file) && is_file($pub_file)) {
           $obj = trim(`cat $pub_file`);
           $self=$this->myUnserialize_object($obj);
           $this->pub_values = array();
           foreach ($this->pub_vars as $var) $this->pub_values[$var]=$self->$var;
           if (!$this->auth_session)
              foreach ($this->pub_vars as $var) if (property_exists($this,$var)) $this->$var=$this->pub_values[$var];
        }
    }

/********************************************************
* save_workspace
********************************************************/
    function save_workspace() {
        # Save with the authorization unchecked
        $auth_session_check=$this->auth_session_check;
        $this->auth_session_check=0;
        $this->save_session(1);
        $this->auth_session_check=$auth_session_check;
        $tmpdir=$this->tmpdir;
        $sessdir=$this->sessdir.'/'.$this->sessid;
        if ( is_dir($sessdir)) `rm -rf $sessdir`;
        `cp -rf $tmpdir $sessdir`;
        if (is_readable("$sessdir/workflow")) `rm -f $sessdir/workflow`;
        $this->save_session();
    }

/********************************************************
* restore_workspace
********************************************************/
    function restore_workspace() {
        if (strlen($this->sessid)>0) {
           $sessid=$this->sessid;
           $this->set_new_session();
           $this->sessid=$sessid;
           $sessdir=$this->sessdir;
           $tmpdir=$this->tmpdir;
           `cp -rf $sessdir/$sessid/* $tmpdir/`; #*/
        # compliant with previous version (2.7.1)
            $chk_matrix_file=$this->querydir.'/'.$this->chk_matrix_file;
            $imp_matrix_file=$this->querydir.'/'.$this->imp_matrix_file;
            if (!is_readable("$chk_matrix_file") && is_readable("$imp_matrix_file"))
                `cp $imp_matrix_file $chk_matrix_file`;
        # -- end --
           $this->need_to_copy=0;
           $this->reload_session=1;
           $this->restore_pub_access($this->tmpdir.'/'.$this->PUB_SESSION_FILE);
           $this->save_session();
        }
    }

/********************************************************
* delete_workspace
********************************************************/
    function delete_workspace($sessid) {
        $sessdir=$this->sessdir.'/'.$sessid;
        if ( is_dir($sessdir)) `rm -rf $sessdir`;
    }

/********************************************************
* Get/Set Description
********************************************************/
    function set_descr($descr) {
        $filedescr=$this->tmpdir.'/'.$this->sessdescr;
        if (strlen($descr))
           `echo "$descr" > $filedescr`;
    }

    function get_descr() {
        $filedescr=$this->tmpdir.'/'.$this->sessdescr;
        $descr='none';
        if (is_readable($filedescr))
            $descr=`cat $filedescr`;
        return($descr);
    }

/********************************************************
* inner_Authentification
********************************************************/
    function inner_authentification() {
        list($user,$passwd) = explode(':',base64_decode($this->xlp_encoded_tmp));
        $passwd_md5=trim(`echo '$passwd' | /usr/bin/openssl dgst -md5 | cut -d '=' -f2`);
        $passwdfile=$this->passwd;
        $RET=trim(`grep "^$user:.*:$passwd_md5" $passwdfile 1>&2 2>/dev/null; echo $?`);
        $lp_ok = $RET==0 ? 1 : 0;
        $this->xlp_encoded=0;
        return $lp_ok;
    }

/********************************************************
* set_Authentification
********************************************************/
    # Set Authentification
    function set_authentification() {

        # is Authentification already checked for this session ?
        if ($this->auth_session && $this->auth_session_check ) return 1;

        # unchecked the Authentication for this session
        $this->reset_auth();

        $lp_ok = 0;
        do {
           # Submitted a login/password?
           if (! $this->xlp_encoded_tmp ) break;

           # if a previous one, is it the same login name ?
           $arr_lp = explode(':',base64_decode($this->xlp_encoded_tmp));
           $Login = $arr_lp[0];
           if ($this->auth_session && $Login!=$this->ulogin) break;

           # otherwise, is it a valid access one ?
           $lp_ok = $this->inner_authentification();

        } while(0);

        # if yes, keep this one, and checked the Authentification as valid.
        if ($lp_ok) {
              if ($this->DEBUG) $this->print_log("Auth: Check Authentification : Success",$this->tmpdir);
              $this->xlp_encoded=$this->xlp_encoded_tmp;
              $arr_lp = explode(':',base64_decode($this->xlp_encoded));
              $this->ulogin=$arr_lp[0];
              $this->auth_session = 1;
              $this->auth_session_check = 1;
        }
        # No, so leave unchecked the Authentication
        else
           if ($this->DEBUG) $this->print_log("Auth: Check Authentification : Failed",$this->tmpdir);

        $this->xlp_encoded_tmp=0;
        $this->save_session();

        return $lp_ok;
    }

/********************************************************
* logout
********************************************************/
    # Logout : Delete the authentication variables and reload
    function logout() {
        $this->reset_auth(1);
        $this->save_session();
        $this->redirect();
    }

/********************************************************
* reset_auth
********************************************************/
    # reset_auth : Reset the authentication
    function reset_auth($flg=0) {
        $this->auth_session_check = 0;
        if ($flg) {
           $this->xlp_encoded=0;
           $this->auth_session = 0;
           $this->ulogin='';
        }
    }

/********************************************************
* Exec_cmd
********************************************************/
    function Exec_cmd($cmd,$errfile='') {
        $arr_output = array();
        $stderr = strlen($errfile) ? $errfile : $this->tmpdir.'/system_cmd.err';
        exec("$cmd 2>$stderr",$arr_output,$retval);
        if ($retval) $this->cmd_error_msg($cmd,$stderr,$retval);
        return $arr_output;
    }

/********************************************************
* System_cmd
********************************************************/
    function System_cmd($cmd,$errfile='',$append=0) {
        $stderr = strlen($errfile) ? $errfile : $this->tmpdir.'/system_cmd.err';
        if ($append)
           $retval=trim(`$cmd 2>>$stderr; echo $?`);
        else
           $retval=trim(`$cmd 2>$stderr; echo $?`);
        if ($retval) $this->cmd_error_msg($cmd,$stderr,$retval);
        return $retval;
    }

/********************************************************
* System_cmd
********************************************************/
    function Kill_cmd($cmdstr) {
        $pstr=trim(`ps aux | grep '$cmdstr' | head -1`);
        $pid=trim(`ps aux | grep '$cmdstr' | head -1 | cut -d' ' -f2`);
        $retval=trim(`kill -1 $pid`);
        return "$pid, $pstr";
    }

/********************************************************
* my(Un)Serialize_object
********************************************************/
    function mySerialize_object( $obj ) {
        return base64_encode(serialize($obj));
    }

    function myUnserialize_object( $txt ) {
        return unserialize(base64_decode($txt));
    }

/********************************************************
* save_serialize_object
********************************************************/
    function save_serialize_object($session_file,$str) {
        $fp = fopen($session_file, "w");
        fwrite($fp,$str);
        fclose($fp);
    }

/********************************************************
* redirect
********************************************************/
    # Redirect to the page myurl/<parameters>'
    function redirect($param_url='') {
        $url = strlen($param_url) ? $this->myurl."/$param_url" : $this->myurl;
        header("Location: $url");
        exit(0);
    }

/********************************************************
* genKEY
********************************************************/
    # Generate a KEY (30  alpha-num. char. )
    function genKEY() {
        return md5(uniqid(rand(),true));
    }

/********************************************************
* genID
********************************************************/
    function genID() {
        $letters='ABCDEFGHIJKLMNOQRSTUVWXYZ';
        $numbers='0123456789';
        $length=6;
        $string = $letters[mt_rand(0,strlen($letters))];
        for ($p=1; $p<$length; $p++)
            $string .= $numbers[mt_rand(0,strlen($numbers))];
        return $string;
    }

/********************************************************
* cmd_error_msg
********************************************************/
    # Generate the message when a CMD failed into the debug file
    function cmd_error_msg ($cmd,$stderr,$retval) {
        $this->error++;
        $this->ERRORMSG.='ERROR'.$this->error.":&nbsp;(retval=$retval)&nbsp; - Func=".$this->func.'<BR>';
        $this->ERRORMSG.='CMD:&nbsp;'.$cmd.'<BR>===>&nbsp;'.$this->print_out($stderr).'<BR><BR>';
    }
/********************************************************
* getmyip()
********************************************************/
    function get_ip () {
        if (isset($_SERVER["HTTP_X_FORWARDED_SERVER"])) {
           $ips = explode(',', $_SERVER["HTTP_X_FORWARDED_FOR"]);
           $myip = $ips[0];
        }
        else
           $myip = $_SERVER["REMOTE_ADDR"];
        return $myip;
    }

/********************************************************
* Tracing
********************************************************/
    # Print a message into the debug file
    function Tracing () {
        $httpd_method = $this->http_method;
        $URI = $_SERVER["REQUEST_URI"];
        $date = date('r');
        $SESSID=$this->sessid;
        $myip = $this->get_ip();
        $ulogin = $this->ulogin;
        $tracingfile = $this->tracing."/$myip";
        `echo "$date - $ulogin - $SESSID - $httpd_method $URI " >> $tracingfile`;
    }

/********************************************************
* print_log
********************************************************/
    # Print a message into the debug file
    function print_log ($msg,$tmpdir="") {
        $sep = preg_match("/^(GET |POST )/",$msg) ? '' : '===' ;
        $myip = $this->get_ip();
        $msg_log = sprintf("%s $sep %s",$myip,$msg);
        if (!strlen($tmpdir)) $tmpdir=$this->tmpdir;
        `echo "$msg_log" >> $tmpdir/debug`;
    }

/********************************************************
* print_out
********************************************************/
    function print_out($outfile) {
        if (is_readable("$outfile"))
           return `cat $outfile`;
        else
           return '';
    }

/********************************************************
/** Replace or remove characters with accents
 *  @param string $str the string to be process
********************************************************/
    function wd_remove_accents($str, $charset='utf-8')
    {
        $str = htmlentities($str, ENT_NOQUOTES, $charset);
        
        $str = preg_replace('#&([A-za-z])(?:acute|cedil|caron|circ|grave|orn|ring|slash|th|tilde|uml);#', '\1', $str);
        $str = preg_replace('#&([A-za-z]{2})(?:lig);#', '\1', $str); // pour les ligatures e.g. '&oelig;'
        $str = preg_replace('#&[^;]+;#', '', $str); // supprime les autres caractères
        return $str;
    }

/********************************************************
/** Prettifies an XML string into a human-readable and indented work of art
 *  @param string $xml The XML as a string
 *  @param boolean $html_output True if the output should be escaped (for use in HTML)
********************************************************/
    function xmlpp($xml, $html_output=false) {
       $xml_obj = new SimpleXMLElement($xml);
       $level = 4;
       $indent = 0; // current indentation level
       $pretty = array();

       // get an array containing each XML element
       $xml = explode("\n", preg_replace('/>\s*</', ">\n<", $xml_obj->asXML()));

       // shift off opening XML tag if present
       if (count($xml) && preg_match('/^<\?\s*xml/', $xml[0])) {
          $pretty[] = array_shift($xml);
       }

       foreach ($xml as $el) {
          if (preg_match('/^<([\w])+[^>\/]*>$/U', $el)) {
             // opening tag, increase indent
             $pretty[] = str_repeat(' ', $indent) . $el;
             $indent += $level;
          } else {
             if (preg_match('/^<\/.+>$/', $el)) {
                $indent -= $level;  // closing tag, decrease indent
             }
             if ($indent < 0) {
                $indent += $level;
             }
             $pretty[] = str_repeat(' ', $indent) . $el;
          }
       }
       $xml = implode("\n", $pretty);
       return ($html_output) ? htmlentities($xml) : $xml;
   }

} // class
