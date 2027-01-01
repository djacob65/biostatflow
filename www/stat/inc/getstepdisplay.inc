<?php
/*
 * getstepdisplay.inc
 * August 24th 2010
 * Laurent Gil - CBiB
 * Displays the 'previous step' and 'next step' buttons.
 */
 

$stab = $_GET['steptab']  ? $_GET['steptab']   : $_POST['steptab'];

if ($stab) {
    $prevtab = $stab-1;
    $nexttab = $stab+1;
}

$pstep = "<td align='left'><span class='x2dbi_step_b' onclick=\"toogle($prevtab);\"><img style='vertical-align:middle;' src='$urlroot/img/pstep.png' alt='previous step'> previous step</span></td>";
$nstep = "<td align='right'><span class='x2dbi_step_b' onclick=\"toogle($nexttab);\">next step <img style='vertical-align:middle;' src='$urlroot/img/nstep.png' alt='next step'></span></td>";

$html_step = "<table width='100%' cellspacing='0' cellpadding='0'>";

switch ($stab) {
    case 1:
        $html_step .= "<tr></tr>"; break;
    case 2:
        $html_step .= "<tr>$pstep$nstep</tr>"; break;
    case 3:
        $html_step .= "<tr>$pstep</tr>"; break;
    default: break;
}

$html_step .= '</table>';
 
echo $html_step;
?>
