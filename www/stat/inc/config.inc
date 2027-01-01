<?php
/* ID config.inc v1.0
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

/*
   http:// ... /bsflow/view/XXXX  short url for  http:// ... /bsflow/session/SESS_XXXX
*/

# Instanciate a new configuration session
include('x2bswf_config.inc');
$conf = new x2bswf_config(array('-conf'=>"conf/x2bswf.conf",'-global'=>FALSE));

# Sofware Version
$x_version = $conf->VERSION;
$copyright = $conf->COPYRIGHT;

#----------------------------------------------
# Populate some variables (cf conf/x2bswf.conf)
#----------------------------------------------

# DEBUG status
$DEBUG          = $conf->DEBUG;

# Directories
$tmpdir         = $conf->tmpdir;
$querydir       = $conf->querydir;
$bswfdir        = $conf->bswfdir;
$urlroot        = $conf->urlroot;

# Some files names
$datasets_file    = "$querydir/datasets";
$xmlquery_file    = "$querydir/query.xml";
$asso_file        = "$querydir/associations";
$color_file       = "$querydir/colors";
$xmlasso_file     = "$querydir/associations.xml";
$filters_file     = "$querydir/filters";

# The uploaded/checked files names
$imp_matrix_file  = $conf->imp_matrix_file;
$imp_asso_file    = $conf->imp_asso_file;
$imp_color_file   = $conf->imp_color_file;
$chk_matrix_file  = $conf->chk_matrix_file;
$chk_asso_file    = $conf->chk_asso_file;
$chk_color_file    = $conf->chk_color_file;

# HELP File (Tutorial)
$tutorial = $conf->URL_TUTORIAL;

#----------------------------------------------
# A requested function ?
#----------------------------------------------
if ($conf->func) {
  # include the appropriate script for the requested function.
  $func = $conf->func;
  $prog = "./stat/inc/get$func.inc";
  @include $prog;
  if ($conf->error) include('errorpopup.inc');
  exit;
}

#----------------------------------------------
# If Uploaded Dataset
#----------------------------------------------
if (isset($_FILES['inp_matrixfile'])) {
  $upload_launch=1;
  include ('uploaddataset.inc');
  if ($conf->error) include('errorpopup.inc');
  exit;
}

# We will arrive here only to initialize the web interface (see main.inc).
# After that, all calls are made in AJAX javascript with a specified 'func'
# namely : datasets, attributs, filters, browse, data, xml, count, reset, listqueries, ...

?>
