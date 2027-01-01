<?php
/*
 * getcaptcha.inc
 * Mars. 2012
 * Daniel Jacob - CBiB
 */
$text = rand(10000,99999);

$_SESSION["vercode"] = $text;

$height = 25;
$width = 60; 

header("Content-Type: image/png");
$im = imagecreate($width, $height) or die("Impossible d'initialiser la bibliothèque GD");
$black = imagecolorallocate($im, 0, 0, 0); 
$white = imagecolorallocate($im, 255, 255, 255); 
$font_size = 14; 

imagestring($im, $font_size, 5, 5,  $text, $white);
imagepng($im);
imagedestroy($im);

?>