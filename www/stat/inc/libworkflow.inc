<?php
/*
 * stat/inc/libworkflow.inc
 * Laurent Gil - CBiB (11/05/2010)
 *
 * Gathers methods concerning the workflow building interface
 */



/*
 * Write the workflow, according to the interface (new settings, new processor, ...)
 * $wf_file: file name (with absolute path) of the workflow "def" file.
 *              e.g. /var/www/x2bswf/tmp/<session_id>/bswf/workflow
 */

function init_workflow ($wfdir) {
    global $conf;
    if (is_readable("$wfdir/workflow.orig")) {
       $conf->System_cmd("grep 'SUPPL=1' $wfdir/workflow.orig > $wfdir/workflow.suppl");
       $tmp_array=$conf->Exec_cmd("cat $wfdir/workflow.orig");
       $conf->System_cmd("touch $wfdir/workflow.select");
       $n=1;
       foreach ($tmp_array as $value)
           if (!preg_match("/SUPPL=1/",$value)) {
              $conf->System_cmd("echo '$n:$value' >> $wfdir/workflow.select");
              $n++;
           }
    }
}

function write_workflow ($wfdir) {
    global $_POST,$conf;

    # Get analysis list/name from the interface
    $list_procid=array();
    $arr_proc = array();
    foreach ($_POST as $key => $value)
        if (preg_match("/^p([^_]+)_processor$/", $key, $res)) {
            $arr_proc[$res[1]] = $value;
            $list_procid[]=$res[1];
        }
    $wf_file = "$wfdir/workflow.params";
    # For each analysis
    sort($list_procid,SORT_NUMERIC);
    if (count($list_procid)>0) $conf->System_cmd("rm -f $wf_file");
    foreach ($list_procid as $indx) {
        $proc = $arr_proc[$indx];
        $arr_proc_var = array();
        # Get analysis settings and write it into the new workflow file
        foreach ($_POST as $key => $value)
            if (preg_match("/^p([^_]+)_(.+)$/", $key, $res) && $res[1] == $indx && $res[2] != 'processor')
                array_push($arr_proc_var,"$res[2]=$value");
        $str_proc = "$indx:$proc@".implode(';',$arr_proc_var);
        `echo "$str_proc" >> $wf_file`;
    }
}

?>
