<?php
/*
 * getautocompl.inc
 * May 2012
 * DJ - INRA
 * Gets and returns the list of items, corresponding to a selected attribute
 */


/*
 * Formats the list of items founds
 * $begin: letter or word entered by the user
 * $liste: list of items, corresponding to the selected attribute
 */

$separator      = $conf->separator;
$separator_char = $conf->separator_list[$separator];
$separator_ext  = $conf->separator_ext[$separator];

function generateOptions($begin,$liste) {
    $MAX_RETURN = 10;
    $i = 0;
    foreach ($liste as $element) {
        if ($i<$MAX_RETURN && substr(strtolower($element), 0, strlen($begin))==$begin) {
            $element = preg_replace('/&/','&amp;',$element);
            echo(utf8_encode("<option>".$element."</option>"));
            $i++;
        }
    }
}

#//////////////////////////////////////////////////////////////////////////////////////////////////////////

$FILECOL="$bswfdir/names";
if (preg_match("/^(sample|features)$/i",$_GET['key'],$matches)) {
   if ($_GET['key'] == 'sample')
       $CMD = "cat \$(ls $bswfdir/?_*.$separator_ext | grep -v factors | sort | tail -1) | awk -F';' '{ print \$1 }' | sed '1d' > $FILECOL";
   else {
       $CMD = "head -1 \$(ls $bswfdir/?_*.$separator_ext | grep -v factors | sort | tail -1) | tr -d '\"' | sed -e \"s/$separator_char/\\n/g\"  | sed '1d' > $FILECOL";
       if (is_readable("$bswfdir/association.$separator_ext"))
           $CMD .= "; cat $bswfdir/association.$separator_ext | cut -d'$separator_char' -f2 | grep -v CLID | sort | uniq | tr -d '\"' >> $FILECOL";
   }
}
if (preg_match("/^(factor1|factor2)$/i",$_GET['key'],$matches)) {
   $id = ($_GET['key'] == 'factor1') ? '2' : '3' ;
   $CMD = "cat \$(ls $bswfdir/?_factors.$separator_ext | sort | tail -1) | tr -d '\"' | sed '1d' | sed -e 's/\"//g' | awk -F\"$separator_char\" '{ print \$$id }' | sort | uniq > $FILECOL";
}

if ($conf->System_cmd($CMD)==0) {

    // Gets the list of items for the selected attribute
    $liste=$conf->Exec_cmd("cat $FILECOL");

    // HTML code returned
    header('Content-Type: text/xml;charset=utf-8');
    echo(utf8_encode("<?xml version='1.0' encoding='UTF-8' ?><options>"));

    if (count($liste) && !preg_match('/^\s?WARNNING/', $liste[0])) {
        if (isset($_GET['begin'])) {
            $begin = utf8_decode($_GET['begin']);
        } else {
            $begin = "";
        }
        $begin = strtolower($begin);

        // Formats the list of items
        generateOptions($begin,$liste);
    }
    else {
        echo '<option></option>';
    }
    echo("</options>");
}

?>
