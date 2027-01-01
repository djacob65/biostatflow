/**************************************************
 * bswf.js
 * (C) CBiB / INRA - DJ - 2010
 * Authors: Daniel Jacob, Laurent Gil
 * Updated by DJ in 2011
 * Methods to manages the workflow form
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
var timer0=-1;
var timer1=-1;
var timer2=-1;

//-------------------------------------------
// WORKFLOW

function javascript_abort()
{
   throw new Error('Error: Some parameters need to be defined');
}

// ---------------------------------
// STOP Button
// ---------------------------------
function getstop()
{
     procStop=1;
     if (procTimer) clearTimeout(procTimer);
     cmd_batch();
}

function get_wflist (wfname,resetds)
{
    if (texte = AjaxCall(url+'?func=wflist&wfname='+wfname+'&resetds='+resetds)) {
         setInnerHTML(document.getElementById('bswf_select'),texte);
    }
}

function reload_wflist (wfname,wfdsname)
{
    if (onlyresults==1) return;
    if (texte = AjaxCall(url+'?func=wflist&wfname='+wfname+'&wfdsname='+wfdsname,'bswf_select')) {
         setInnerHTML(document.getElementById('bswf_select'),texte);
    }
}

/*
 * Gets the selected intermediate dataset (once a "launch analysis" have been done) and changes the workflow display.
 * select_element: identifier of the selected dataset into the proposed list. 
 */
function get_wfdataset (select_element)
{
    var mywfindx = document.getElementById(select_element).selectedIndex;
    var mywfds = document.getElementById(select_element).options[mywfindx].value;
    data = '&WF_reset=0&WF_myds='+mywfds;
    show_waitdiv();
    AjaxCall(url+'?func=wfdsid&wfdsname='+mywfds);
    var params = get_params_from_processors();
    Async_AjaxCall(url+'?func=mywf','bswf_procs', function(url,div, texte) {
       setInnerHTML(document.getElementById(div),texte);
       hide_waitdiv();
    }, params+data);
}

function get_processors (select_element)
{
    var mywfindx = document.getElementById(select_element).selectedIndex;
    if (mywfindx==0) {
        htmltext = '<br><fieldset class="bcolor x2dbi_shadow1"><div class="bcolor"><br>&nbsp;&nbsp;<div id="params_liste"><i>No processors</i></div><br></div></fieldset>';
        document.getElementById('bswf_procs').innerHTML = htmltext;
        return;
    }
    var mywfname = document.getElementById(select_element).options[mywfindx].value;
    show_waitdiv();
    Async_AjaxCall(url+'?func=mywf','bswf_procs', function(url,div, texte) {
       // Refreshes the "Workflow Selection" fieldset, in the <Workflow> tab
       get_wflist(mywfname,1);
       // Empties the <Results> tab content
       document.getElementById('x2dbi_option3').innerHTML = '';
       // Displays the workflow
       setInnerHTML(document.getElementById(div),texte);
       hide_waitdiv();
    },'WF_reset=1&WF_mydef='+mywfname);
}


/*
 * Get the name of the new processor to add to the workflow and reload the workflow display.
 * select_element: identifier of the selected processor into the proposed list. 
 */
function get_new_processor (select_element)
{
    var data='';
    var mywfds=1000;
    var procdsid=0;
    var params = get_params_processors(0);

    show_waitdiv();

    // If the workflow was already launched and a dataset different from the query was selected
    if (document.getElementById('wfdsname')!=null) {
        procdsid = document.getElementById('wfdsname').selectedIndex;
        if (texte = AjaxCall(url+'?func=procdsid',params)) {
            procdsid = parseInt(texte);
            document.getElementById('wfdsname').selectedIndex=procdsid;
        }
        mywfds = document.getElementById('wfdsname').options[procdsid].value;
        data = data + '&WF_myds='+mywfds+'&WF_loaded=0';
    }

    var mywfindx = document.getElementById(select_element).selectedIndex;
    myproc = document.getElementById(select_element).options[mywfindx].value
    data = data + '&WF_reset=0&WF_newproc='+myproc;

    var div = 'bswf_procs';
    Async_AjaxCall(url+'?func=mywf',div, function(url,div, texte) {
       setInnerHTML(document.getElementById(div),texte);
       hide_waitdiv();
    },params+data);
}

/*
 * Get the name of the new processor to add to the workflow and reload the workflow display.
 * selet_element: identifier of the selected processor into the proposed list. 
 */
function del_suppl_processor (myproc)
{
    data = '&WF_reset=0&WF_delproc='+myproc;
    
    show_waitdiv();
    doIt=confirm('Warning: All results and parameters for this processor will be lost! would you proceed?');
    if (doIt) {
       // If the workflow was already launched and a dataset different from the query was selected
       if (document.getElementById('wfdsname')) {
          var mydsindx = document.getElementById('wfdsname').selectedIndex;
          var mywfds = document.getElementById('wfdsname').options[mydsindx].value;
          data = data+'&WF_myds='+mywfds+'&WF_loaded=0';
       }
       var params = get_params_processors(0);
       if (texte = AjaxCall(url+'?func=mywf',params+data))
          setInnerHTML(document.getElementById('bswf_procs'),texte);
       if (texte = AjaxCall(url+'?func=launch','WF_launch=0&WF_viewlst=1&WF_save=0'))
              setInnerHTML(document.getElementById('x2dbi_option3'),texte);
    }
    hide_waitdiv();
}

function reset_processors ()
{
    doIt=confirm('Warning: All results and parameters of the workflow will be lost! would you proceed?');
    if (doIt) {
       var texte  = '';
       document.getElementById('bswf_procs').innerHTML = texte;
       show_waitdiv();
       // Refreshes the "Workflow Selection" fieldset, in the <Workflow> tab
       get_wflist(0,1);
       // Empties the <Results> tab content
       document.getElementById('x2dbi_option3').innerHTML = '';
       hide_waitdiv();
    }
}

get_params_from_processors = function (data, ftest) {
    return(data);
}


function get_params_processors (ftest) {
    var data = get_params_from_processors(data, ftest);
    return(data);
}

var cmd_batch = function (cmdtext) {
    show_overlay(0);
    div = 'x2dbi_option3';
    procRun=0;
    Async_AjaxCall(url+'?func=launch',div, function(url,div, texte) {
        setInnerHTML(document.getElementById(div),texte);
        if (procRun) {
            show_overlay(0);
            procTimer=window.setTimeout( "cmd_batch()", procRefresh );
        }
        else {
            hide_overlay();
            get_result_processors ('bswf.log');
        }
    },'&WF_viewlst=1&WF_stop='+procStop);
}

function launch_processors (mywfds)
{
    div = 'x2dbi_option3';
    var params = get_params_processors(1);
    if (params) {
       show_overlay(0);
       if (!reload_session && ds_source == 'build') check_and_update_filters();
       procRun=0;
       Async_AjaxCall(url+'?func=launch',div, function(url,div, texte) {
           setInnerHTML(document.getElementById(div),texte);
           toogle(3);
           if (procRun) {
               show_overlay(0);
               procTimer=window.setTimeout( "cmd_batch()", procRefresh );
           }
           else {
               hide_overlay();
               get_result_processors ('bswf.log');
           }
           hide_waitdiv();
       },params+'&WF_launch=1&WF_myds='+mywfds);
    }
}

function get_result_processors (filename)
{
    var data = 'WF_launch=0';
    data = data + '&filename='+filename;
    show_waitdiv();
	if (/\.html/.test(filename))
		Async_AjaxCall(url+'?func=launch','outputdiv', function(url,div, texte) {
			document.getElementById(div).innerHTML=texte;
			o1div_resize();
			hide_waitdiv();
		},data );
	else 
		Async_AjaxCall(url+'?func=launch','outputdiv', function(url,div, texte) {
			setInnerHTML(document.getElementById(div),texte);
			prettyPrint();
			o1div_resize();
			hide_waitdiv();
		},data );
}

function check_launch(idlaunch,idtitle)
{
    if (document.getElementById(idlaunch).checked )
       document.getElementById(idtitle).setAttribute("class", "title");
    else
       document.getElementById(idtitle).setAttribute("class", "title_red");
}

function o1div_resize()
{
     var divpos=findPos(document.getElementById('o1')); 
     var wsize=WindowSize();
     document.getElementById('o1').style.width = (wsize[0]-divpos[0]-3) + "px";
     document.getElementById('o1').style.height = (wsize[1]-divpos[1]-3) + "px";
}

function expandOneCatfile (elementname, container)
{
   var elem=document.getElementById(container)
   var list = elem.getElementsByTagName('img')
   for (i=1; i<list.length; i++) if (list[i].id.length) switchTo('catfilep'+(list[i].id.match(/catfilep(.*)img/))[1],'off')
   switchTo(elementname,'on')
}

function img_zoom(flg)
{
    var elt=document.getElementById('img_png');
    clearInterval(timer0);
    var img_width=elt.width*1;
    var img_height=elt.height*1;
    var img_ratio=img_height/img_width;
    if (flg) { if(img_width < 3000) img_width += 20; timer0=setInterval("img_zoom(1)",10); }
    else     { if(img_width > 800)  img_width -= 20; timer0=setInterval("img_zoom(0)",10); } 
    elt.height = Math.round(img_ratio*img_width);
    elt.width  = img_width;
    slipscroll();
}
function img_slip(flg)
{
    var imgdiv=document.getElementById('o1');
    var sLeft = imgdiv.scrollLeft;
    clearInterval(timer1);
    if (flg) { imgdiv.scrollLeft = sLeft + 25; timer1=setInterval("img_slip(1)",10); }
    else     { imgdiv.scrollLeft = sLeft - 25; timer1=setInterval("img_slip(0)",10); }
}
function img_scroll(flg)
{
    var sTop = document.getElementById('o1').scrollTop;
    clearInterval(timer2);
    if (flg) { document.getElementById('o1').scrollTop = sTop + 25; timer2=setInterval("img_scroll(1)",10); }
    else     { document.getElementById('o1').scrollTop = sTop - 25; timer2=setInterval("img_scroll(0)",10); }
}
function slipscroll()
{
  var imgdiv=document.getElementById('o1');
  var image=document.getElementById('img_png');
  if (image.width>parseInt(imgdiv.style.width))   { document.getElementById('imgbSlipL').style.opacity=1;
                                                    document.getElementById('imgbSlipR').style.opacity=1;   }
  else                                            { document.getElementById('imgbSlipL').style.opacity=0;
                                                    document.getElementById('imgbSlipR').style.opacity=0;   }
  if (image.height>parseInt(imgdiv.style.height)) { document.getElementById('imgbScrollL').style.opacity=1;
                                                    document.getElementById('imgbScrollR').style.opacity=1; }
  else                                            { document.getElementById('imgbScrollL').style.opacity=0;
                                                    document.getElementById('imgbScrollR').style.opacity=0; }
}
function img_event(elem, caller, flg) {
   var box = document.getElementById(elem)
   var fstart = function (e) {
       caller(flg); e.preventDefault(); if (e.stopPropagation) { e.stopPropagation() } else { e.cancelBubble = true }
   }
   var fstop = function (e) {
       clearInterval(timer0); clearInterval(timer1); clearInterval(timer2);
       e.preventDefault(); if (e.stopPropagation) { e.stopPropagation() } else { e.cancelBubble = true }
   }
   box.addEventListener('mousedown', fstart, false)
   box.addEventListener('mouseup', fstop, false)
   box.addEventListener('touchstart', fstart, false)
   box.addEventListener('touchend', fstop, false)
}


