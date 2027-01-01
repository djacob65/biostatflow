/**************************************************
 * stat.js
 * (C) CBiB / INRA - DJ - 2010
 * Authors: Daniel Jacob, Laurent Gil
 * Updated by DJ in 2011
 * Main methods to manages the interface of X2BSWF
 **************************************************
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

/* Elements DHTML */

var NBonglets = 3;
var NBoptions = 4;

var opactif = 0;

var sessid = "";
var reload_session = 0;
var new_session = 1;
var save_session = 1;

var onlycore = 0;
var onlyresults = 0;
var ds_source="import";

var procTimer=0;
var procRun=0;
var procStop=0;
var procRefresh=10000;

function show_elem(elem)
{
    if (document.getElementById(elem).style.visibility != null)
        document.getElementById(elem).style.visibility='visible';
}

function hide_elem(elem)
{
    if (document.getElementById(elem).style.visibility != null)
        document.getElementById(elem).style.visibility='hidden';
}

function show_waitdiv()
{
    document.getElementById('x2dbi_myWAIT').style.visibility="visible";
}

function hide_waitdiv()
{
    document.getElementById('x2dbi_myWAIT').style.visibility="hidden";
}

function show_overlay(op)
{
    show_elem('overlay')
    if (op) show_elem('bUploadStop')
    else    show_elem('x2dbi_button6')
    hide_elem('x2dbi_button7')
    hide_elem('x2dbi_button8')
}

function hide_overlay()
{
    hide_elem('overlay')
    hide_elem('bUploadStop')
    hide_elem('x2dbi_button6')
    if (new_session)
       show_elem('x2dbi_button7')
    if (save_session)
       show_elem('x2dbi_button8')
}

function toogle (op)
{
        for (var i=0; i<NBonglets; i++)
            document.getElementById('x2dbi_onglet'+(i+1)).className="x2dbi_onglet1 x2dbi_bg";
        for (var i=0; i<NBoptions; i++)
            hide_elem('x2dbi_option'+(i+1));
        if (op>1) display_step_button(op); // Step buttons
        else      hide_step_button();
        show_elem('x2dbi_option'+op)
        
        if (op<=NBonglets)
           document.getElementById('x2dbi_onglet'+op).className="x2dbi_onglet2 x2dbi_bg";
        opactif = op;
        if ( document.getElementById('wfdsname')!=null && op==3) {
            hide_elem('x2dbi_gauche');
            document.getElementById('x2dbi_corediv').style.left='0px';
        }
        else if (onlycore==0) {
            show_elem('x2dbi_gauche');
            document.getElementById('x2dbi_corediv').style.left='180px';
        }
}

function goURL (theURL)
{
    location.replace(theURL);
}

//-------------------------------------------
// Method to displays the 'previous step' and 'next step' buttons on the top of the page.
// tab: value of the current tab
//-------------------------------------------
function display_step_button (tab)
{
    var sdiv  = 'x2dbi_step';
    var sdata = 'func=stepdisplay&steptab='+tab;
    if (texte = AjaxCall(url+'?'+sdata))
       document.getElementById(sdiv).innerHTML = texte;
    document.getElementById(sdiv).style.visibility='visible';
}
function hide_step_button ()
{
    var sdiv  = 'x2dbi_step';
    document.getElementById(sdiv).style.visibility='hidden';
}


// ---------------------------------
// Displays the "Selects dataset source" form, in the Dataset tab.
// ---------------------------------
function check_dataset_choice(ds_source)
{
     var div = 'x2dbi_dataset_choice';

     // Displays the import file form
     if (ds_source == 'import') {
        var data='func=importeddataset';
        if (texte = AjaxCall(url+'?'+data)) {
           document.getElementById(div).innerHTML = texte;
        }
     }
}

  ///////////////////////////
 //      SESSIONs         //
///////////////////////////


// ---------------------------------
// Displays the "Selects session" form
// ---------------------------------
function do_save_session(flg)
{
     var div='x2dbi_loadsave';
     var data='func=savesession';
     show_waitdiv();
     if (flg) {
        var descr = document.getElementById('SAVE_descr').value;
        var v1=document.getElementById('onlycore').checked ? '1' : '0' ;
        var v2=document.getElementById('onlyresults').checked ? '1' : '0' ;
        var v3=document.getElementById('viewRlog').checked ? '1' : '0' ;
        var v4=document.getElementById('EXPORT').checked ? '1' : '0' ;
        data2 = 'descr='+descr+'&onlycore='+v1+'&onlyresults='+v2+'&viewRlog='+v3+'&EXPORT='+v4;
        if (texte = AjaxCall(url+'?'+data,data2)) {
           setInnerHTML(document.getElementById(div),texte);
           hide_waitdiv();
        }
     }
     else {
        if (texte = AjaxCall(url+'?'+data)) {
           setInnerHTML(document.getElementById(div),texte);
           show_popupdiv('x2dbi_loadsave','loadsave_header');
           hide_waitdiv();
        }
     }
}

// ---------------------------------
// Delete a session
// ---------------------------------
function delete_session(entry)
{
     var data='func=deletesession';
     if (confirm('Are you sure you want to delete the session '+entry+'?')) {
         var data2 = 'session='+entry;
         if (texte = AjaxCall(parent.url+'?'+data,data2)) {
            window.location.reload();
         }
     }
}

////////////////////
// IMPORT DATASET //
////////////////////

// ---------------------------------
// Gets the import file type: all the dataset in 1 file or the factor file and the matrix file.
// rad: value of the checked radiobutton
// ---------------------------------
function get_import_type_form(rad)
{
     div = 'importform';
     var data='func=importeddataset&importtype='+rad+'&resetform=1';
     if (texte = AjaxCall(url+'?'+data)) {
        document.getElementById(div).innerHTML = texte;
        document.getElementById('file_msg').innerHTML = '';
        reset_wf_form();
     }
}

// ---------------------------------
// Refresh the dataset upload form
// error: error message or next step button
// status1: displays a picture at the right of the dataset file form
// status2: displays a picture at the right of the association file form
// file1: dataset file name
// file2: association file name
// ---------------------------------
function refresh_upload(msg,statusf1,statusf2)
{
    document.getElementById('f1_status').innerHTML = statusf1;
    document.getElementById('f2_status').innerHTML = statusf2;
    document.getElementById('file_msg').innerHTML =  msg;
    var is_ok = msg.substring(0,5);
    if (is_ok != 'ERROR')
       get_wflist();
    else
       reset_wf_form();
}

function upload_batch ()
{
    selindx = document.getElementById('importtype').selectedIndex;
    var importtype = document.getElementById('importtype').options[selindx].value;
    selindx = document.getElementById('importfac').selectedIndex;
    var importfac = document.getElementById('importfac').options[selindx].value;
    selindx = document.getElementById('separator').selectedIndex;
    var separator = document.getElementById('separator').options[selindx].value;

    var div='infods';
    procRun=0;
    show_overlay(1);
    Async_AjaxCall(url+'?func=verifds',div, function(url,div, texte) {
        setInnerHTML(document.getElementById(div),texte);
        if (procRun && !procStop)
            procTimer=window.setTimeout( "upload_batch()", 2000 );
    },'&importtype='+importtype+'&importfac='+importfac+'&separator='+separator+'&upload_stop='+procStop);

}

// ---------------------------------
// STOP Upload Button
// ---------------------------------
function getUploadStop()
{
     procStop=1;
     if (procTimer) clearTimeout(procTimer);
     upload_batch();
     hide_overlay();
}

// --------------------------------
// Remove the select form
// --------------------------------
function reset_wf_form()
{
    document.getElementById('bswf_select').innerHTML = '<br>&nbsp;&nbsp;<div id="params_liste"><i>No selection</i></div><br>';
    document.getElementById('bswf_procs').innerHTML = '';
}


// ---------------------------------
// HELP button
// ---------------------------------
function gethelp(page,section)
{
       window.open(page+'?id='+section,'_blank');
}

// ---------------------------------
// Change the color of the number in the text field "COUNT"
// param: 0 => green ; 1 => red
// ---------------------------------
function change_count_color(param)
{
   if (document.getElementById('x2dbi_count')) {
      if (param) {
         document.getElementById('x2dbi_count').style.color='red';
         document.getElementById('x2dbi_count').style.textDecoration='line-through';
      }
      else {
         document.getElementById('x2dbi_count').style.color='green';
         document.getElementById('x2dbi_count').style.textDecoration='none';
      }
   }
}


// ---------------------------------
// Reset Attributes and Filters
// ---------------------------------
function reset_all()
{
     check_dataset_choice(ds_source);
     reset_wf_form();
}

// ---------------------------------
// Login/Logout buttons
// ---------------------------------
function getlogin(flg)
{
    var div='x2dbi_loadsave';
    var data='func=login';
    if (flg) {
       var login = document.getElementById('PU_login').value;
       var password = document.getElementById('PU_passwd').value;
       data2 = 'PU_login='+login + '&PU_passwd='+password;
       //var lp=new Base64();
       //var data2='xlp_encoded='+lp.encode(login+':'+password);
       if (texte = AjaxCall(url+'?'+data,data2))
           setInnerHTML(document.getElementById(div),texte);
    }
    else
       if (texte = AjaxCall(url+'?'+data)) {
          setInnerHTML(document.getElementById(div),texte);
          show_popupdiv('x2dbi_loadsave','loadsave_header');
       }
}

function getlogout()
{
    var div='x2dbi_loadsave';
    if (texte = AjaxCall(url+'?func=logout')) {
        setInnerHTML(document.getElementById(div),texte);
    };
}

// ---------------------------------
// Displays the "Selects session" form
// ---------------------------------
function do_sign_in(flg)
{
    var div='x2dbi_loadsave';
    var data='func=signin';
    if (flg) {
       var email = document.getElementById('PU_email').value;
       var login = document.getElementById('PU_login').value;
       var password = document.getElementById('PU_passwd').value;
       var password2 = document.getElementById('PU_passwd2').value;
       var vercode = document.getElementById('PU_vercode').value;
       data2 = 'PU_flg='+flg + '&PU_email='+email+ '&PU_login='+login + '&PU_passwd='+password + '&PU_passwd2='+password2 + '&PU_vercode='+vercode;
       //var lp=new Base64();
       //var data2='xlp_encoded='+lp.encode(login+':'+password);
       if (texte = AjaxCall(url+'?'+data,data2))
           setInnerHTML(document.getElementById(div),texte);
    }
    else
       if (texte = AjaxCall(url+'?'+data+'&PU_flg='+flg))
          setInnerHTML(document.getElementById(div),texte);
    show_popupdiv('x2dbi_loadsave','loadsave_header');
}

function noaccess (cat)
{
    show_waitdiv();
    if (texte = AjaxCall(url+'?'+'func=msg&cat='+cat)) {
        document.getElementById('x2dbi_loadsave').innerHTML = texte;
        show_popupdiv('x2dbi_loadsave','loadsave_header');
    }
    hide_waitdiv();
}


// ---------------------------------
// Popup div
// ---------------------------------
function show_popupdiv(div,header)
{
    document.getElementById(div).style.visibility="visible";
    dragdrop_witheader(div,header); // From the dragdrop.js file
}

function hide_popupdiv(div)
{
    document.getElementById(div).style.visibility="hidden";
}

// ---------------------------------
// Help div
// ---------------------------------
function load_helpdiv (proclabel,procname)
{
    show_waitdiv();
    if (texte = AjaxCall(url+'?'+'func=workflowhelp&proclabel='+proclabel+'&procname='+procname)) {
        document.getElementById('x2dbi_helpdiv').innerHTML = texte;
        hide_waitdiv();
        show_popupdiv('x2dbi_helpdiv','help_header');
    }
}


//-------------------------------------------
// INIT

function bswf_init()
{
    if (!onlyresults) {
       if (texte = AjaxCall(url+'?'+'func=datasets'))
           document.getElementById('x2dbi_datasets').innerHTML = texte;
    }
    if (sessid.length) {
       show_waitdiv();
       if (onlyresults) {
           if (texte = AjaxCall(url+'?func=launch','WF_launch=0&WF_viewlst=1&WF_save=0'))
              setInnerHTML(document.getElementById('x2dbi_option3'),texte);
           show_elem('x2dbi_option3');
           reload_session=0;
           hide_waitdiv();
           return;
       }
       if (!reload_session) {
          check_dataset_choice('import');
       }
       else {
          check_dataset_choice(ds_source);
          if (ds_source=='import')
              get_wflist();
          show_waitdiv();
          if (texte = AjaxCall(url+'?func=mywf&WF_reload=1')) {
             if (texte != "0") {
                setInnerHTML(document.getElementById('bswf_procs'),texte);
                if (texte = AjaxCall(url+'?func=launch','WF_launch=0&WF_viewlst=1&WF_save=0'))
                    setInnerHTML(document.getElementById('x2dbi_option3'),texte);
                if (procRun) procTimer=window.setTimeout( "cmd_batch()", 1000 );
                toogle(3);
             }
          }
          reload_session=0;
       }
       if (!onlycore) {
          if (new_session)
             show_elem("x2dbi_button7");
          if (save_session)
             show_elem("x2dbi_button8");
       }
    }
    hide_waitdiv();

    // put the loading image inside the overlay div
    document.getElementById('overlay').style.backgroundImage='url('+MP_PATH+'/img/loadingBlack.gif)';

    // Attributs Div by default
    if (opactif==0) toogle(1);

}

//-------------------------------------------

window.onbeforeunload = function() { if (procRun)
     return 'You have attempted to leave this page. Nevertheless, current process will not be terminated. Just reload this url the next time you want to get your work.'; };
