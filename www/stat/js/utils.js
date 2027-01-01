/**************************************************
 * utils.js
 * (C) CBiB / INRA - DJ - 2010
 * Updated by DJ in 2011
 * Javascript methods/tools to refresh the web interface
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

<!--
// variables utilis?es
var agt = navigator.userAgent.toLowerCase();
var isMac = (agt.indexOf('mac') != -1);
var isOpera = (agt.indexOf('opera') != -1);
var IEver = parseInt(agt.substring(agt.indexOf('msie ') + 5));
var isIE = ((agt.indexOf('msie')!=-1 && !isOpera && (agt.indexOf('webtv')==-1)) && !isMac);
var xhr_object;

document.onmouseup   = null;
document.onmousemove = null;
document.onmousedown = null;

function popup2(page,largeur,hauteur,winname)
{  
  var top=(screen.height-hauteur)/2;   var left=(screen.width-largeur)/2;
  MyWindow=window.open(page,winname,"top="+top+",left="+left+",width="+largeur+",height="+hauteur+","+"location=no , menubar=no, status=no , scrollbars=yes,resizable=1");
  MyWindow.focus();
}

function popup(page,largeur,hauteur)
{  
  popup2(page,largeur,hauteur,"");
}

function opener_reload()
{
  opener.window.location.reload(true);
}

//---------------------------------
// Blocks the enter key to validate a field 
// (Push the enter key will reload the web page)
// This function is placed in the BODY tag
//---------------------------------
function blockenterkey(event)
{
    // Compatibility IE / Firefox
    if(!event && window.event) {
        event = window.event;
    }
    // IE
    if(event.keyCode == 13) {
        event.returnValue = false;
        event.cancelBubble = true;
    }
    // DOM
    if(event.which == 13) {
        event.preventDefault();
        event.stopPropagation();
    }
}

// AJAX
/////////////////////////////////////////////////////////////////
function createXMLHttpRequest()
{
    if (window.XMLHttpRequest) return new XMLHttpRequest();
    if (window.ActiveXObject) {
        var names = [
            "Msxml2.XMLHTTP.6.0",
            "Msxml2.XMLHTTP.3.0",
            "Msxml2.XMLHTTP",
            "Microsoft.XMLHTTP"
        ];
        for(var i in names) { try{ return new ActiveXObject(names[i]); } catch(e){} }
    }
    window.alert("XMLHttpRequest not supported");
    return null; // non supporté
}
//-------------------------------------------
function AjaxCall(fichier,data)
{
     var argv=AjaxCall.arguments;
     var argc=AjaxCall.arguments.length;
     var smethod='POST';
     if (argc<2) {
        smethod='GET';
        data=null;
     }
     if (xhr_object) abortRequest();
     if (xhr_object = createXMLHttpRequest()) {
          xhr_object.open(smethod, fichier, false);
          if (smethod=='POST')
             xhr_object.setRequestHeader("Content-Type","application/x-www-form-urlencoded");
          xhr_object.send(data);
          if(xhr_object.readyState == 4) return(xhr_object.responseText);
          else return(false);
     }
     else return(false);
}
function Async_AjaxCall(fichier,element,callback,data)
{
     var argv=Async_AjaxCall.arguments;
     var argc=Async_AjaxCall.arguments.length;
     var smethod='POST';
     if (argc<4) {
        smethod='GET';
        data=null;
     }
     var retval = false
     if (xhr_object = createXMLHttpRequest()) {
         xhr_object.onreadystatechange = function() { 
         if(xhr_object.readyState == 4) {
            callback(fichier,element,xhr_object.responseText)
         }
     }
     xhr_object.open(smethod, fichier, true);
     if (smethod=='POST')
         xhr_object.setRequestHeader("Content-Type","application/x-www-form-urlencoded");
         xhr_object.send(data);
         retval = true
     }
     return(retval)
}
//-------------------------------------------
function XMLAjaxCall(fichier)
{
     var retxml = false;
     if (xhr_object = createXMLHttpRequest()) {
          xhr_object.open("GET", fichier, false);
          xhr_object.send(null);
          if(xhr_object.readyState == 4) return(xhr_object.responseXML);
     }
     return(retxml);
}
function Async_XMLAjaxCall(fichier,element,callback)
{
     var retval = false
     if (xhr_object = createXMLHttpRequest()) {
         xhr_object.onreadystatechange = function() { 
            if(xhr_object.readyState == 4)
               callback(fichier,element,xhr_object.responseXML)
         }
         xhr_object.open("GET", fichier, true);
         xhr_object.send(null);
         retval = true
     }
     return(retval)
}
// Abort an AJAX request
function abortRequest() {
        //If the request is not ended
        if (xhr_object && xhr_object.readyState > 0 && xhr_object.readyState < 4) {
            //xhr_object.onreadystatechange = null;
            xhr_object.abort();
        }
}
//-------------------------------------------
function getXMLParamsName(xml)
{
    var tabnames = new Array();
    var x = xml.getElementsByTagName("param");
    for (var j=0;j<x[0].childNodes.length;j++) {
       if (x[0].childNodes[j].nodeType != 1) continue;
       tabnames.push(x[0].childNodes[j].nodeName);
    }
    return tabnames;
}
function getXMLParamsValue(xml)
{
    var tabparams = new Array();
    var xmls = new XMLSerializer;
    var x = xml.getElementsByTagName("param");
    for (var j=0;j<x[0].childNodes.length;j++) {
        if (x[0].childNodes[j].nodeType != 1) continue;
        tabparams.push(xmls.serializeToString(x[0].childNodes[j]));
    }
    return tabparams;
}
function getURLParams(url)
{
    var tabparams = new Array();
    if (xml = XMLAjaxCall(url))
        tabparams = getXMLParamsValue(xml)
    return tabparams;
}

/////////////////////////////////////////////////////////////////
// Utilisation Simple : Appel l'url et met ? jour la div par le texte retourne (par ex du code html)
function getText(url,div)
{
    if (texte = AjaxCall(url))
       document.getElementById(div).innerHTML = texte;
}

//-------------------------------------------
// SetInnerHTML S?curis? (via AJAX caller)
(evalScript = function(e){ var h = evalScript.node, s = document.createElement("script"); s.type = "text/javascript"; s.text = e;  h.appendChild(s); h.removeChild(s);}).node = document.getElementsByTagName("head")[0] || document.getElementsByTagName("*")[0];
function setInnerHTML(divContent, HTML) { 
    divContent.innerHTML=HTML
    var re = /<script[^>]+>([^<]+)<\/script>/mgi, re2=/<\/?script([^>])*>/gi, str_src=HTML.match(re);
    if (str_src) { code=str_src[0].replace(re2,""); evalScript(code);  };
    var AllScripts=divContent.getElementsByTagName("script");
    for (var i=0; i<AllScripts.length; i++) {
        var s=AllScripts[i]
        if (s.src && s.src!="") { 
            setTimeout("eval(getFileContent(" + s.src + "))",0)
        } else {
            evalScript(s.innerHTML)
        }
    }
}
/*
function setInnerHTML(divContent, HTML) {
  divContent.innerHTML=HTML; var All=divContent.getElementsByTagName("*"); var AllScripts=divContent.getElementsByTagName("script")
  for (var i=0; i<AllScripts.length; i++) {var s=AllScripts[i]; if(s.src && s.src!="") {setTimeout("eval(getFileContent(" + s.src + "))",0)} else {eval(s.innerHTML)}}
}
*/
//-------------------------------------------
// Cette fonction indique la valeur du bouton radio coch? dans le groupe demand?
function WhichRadio(RadioName)
{
/*
  // Filtre sur le bouton radio recherche et verification de son ?tat
  var Input = document.getElementsByName(RadioName);
  var i=0;
  while (i < Input.length) {
      if(Input[i].type != "radio")
         return 0;
      if (Input[i].checked)
        return Inputs[i].value;
      i=i+1;
  }
  return 0;
*/
  // Recherche des objets de type "input"
  var Inputs = document.getElementsByTagName('input');
  for(i = 0; i < Inputs.length; i++) {
    // filtre sur les radios
    if(Inputs[i].type == "radio") {
      // Filtre sur le bouton radio recherch? et v?rification de son ?tat
      if(Inputs[i].name == RadioName && Inputs[i].checked)
         return Inputs[i].value;
    }
  }
  return "none";
}

// Cette fonction coche le bouton radio ayant la valeur demand?
function SetRadio(RadioName, Valeur)
{
  // Recherche des objets de type "input"
  var Inputs = document.getElementsByTagName('input');
  for(i = 0; i < Inputs.length; i++)
  {
    // filtre sur les radios
    if(Inputs[i].type == "radio")
    {
      // Filtre sur le bouton radio recherch? et sa valeur
      if(Inputs[i].name == RadioName && Inputs[i].value == Valeur)
        Inputs[i].checked = "checked";
    }
  }
}

//-------------------------------------------
// Flip/Flop - Categories/Feeds

function getElementObj(elementname)
{
    return document.getElementById(elementname);
}
function getElementGfx(elementname)
{
    return document.getElementById(elementname + 'img');
}
function switchMainDiv(op)
{
    for (var i=0; i<NBopts; i++) {
            document.getElementById('optionp'+i).style.display='none';
            document.getElementById('opt'+i).innerHTML='<a onclick="switchMainDiv('+i+');">'+opts[i]+'</a>';
    }
    document.getElementById('optionp'+op).style.display='inline';
    document.getElementById('opt'+op).innerHTML='<span>'+opts[op]+'</span>';
    opactif = op;
}

function switchTo(elementname, state)
{
    element = getElementObj(elementname);
    if (element) {
        gfx = getElementObj(elementname + 'img');
        if (state == 'on')
        {
            element.style.display = 'inline';
            if (gfx)
                gfx.src = MP_PATH+'/img/wminus.png';
        }
        else
        {
            element.style.display = 'none';
            if (gfx)
                gfx.src = MP_PATH+'/img/wplus.png';
        }
    }
}
function flipDisplay(elementname)
{
    element = getElementObj(elementname);
    if (element)
        if (element.style.display == 'inline') switchTo(elementname, 'off');
        else                                   switchTo(elementname, 'on');
}

// Changes the visibility of all categories on the page
function flipAllCats(state)
{
    var i;
    for (i=0; i<numcats; i++)
        if (state) switchTo('cat' + i, state);
        else       flipDisplay('cat' + i);
}

// Changes the visibility of all feeds in a Category
function flipFeed(state, whichcat)
{
    var i;
    for (i=0; i<numfeeds[whichcat]; i++)
        if (state) switchTo('cat' + whichcat + 'feed' + i, state);
        else       flipDisplay('cat' + whichcat + 'feed' + i);
}

// Changes the visibility of all feeds on the page
function flipAllFeeds(state)
{
    var i;
    for (i=0; i<numcats; i++) flipFeed(state, i);
}

// Changes the visibility of all items in a category and feed
function flipArticle(state, whichcat, whichfeed)
{
    var i;
    for (i=0; i<numitems[whichcat][whichfeed]; i++)
        if (state) switchTo('cat' + whichcat + 'feed' + whichfeed + 'item' + i, state);
        else       flipDisplay('cat' + whichcat + 'feed' + whichfeed + 'item' + i);
}

// Changes the visibility of all items in a category
function flipAllArticlesInCat(state, whichcat)
{
    var i;
    for (i=0; i<numfeeds[whichcat]; i++) flipArticle(state, whichcat, i);
}

// Changes the visibility of all items on the page
function flipAllArticles(state)
{
    var i;
    for (i=0; i<numcats; i++) flipAllArticlesInCat(state, i);
}

function findPos(obj) {
    var curleft = curtop = 0;
    if (obj.offsetParent) {
        curleft = obj.offsetLeft
        curtop = obj.offsetTop
        while (obj = obj.offsetParent) {
            curleft += obj.offsetLeft
            curtop += obj.offsetTop
        }
    }
    return [curleft,curtop];
}

function WindowSize() {
  var myWidth = 0, myHeight = 0;
  if( typeof( window.innerWidth ) == 'number' ) {
    //Non-IE
    myWidth = window.innerWidth;
    myHeight = window.innerHeight;
  } else if( document.documentElement && ( document.documentElement.clientWidth || document.documentElement.clientHeight ) ) {
    //IE 6+ in 'standards compliant mode'
    myWidth = document.documentElement.clientWidth;
    myHeight = document.documentElement.clientHeight;
  } else if( document.body && ( document.body.clientWidth || document.body.clientHeight ) ) {
    //IE 4 compatible
    myWidth = document.body.clientWidth;
    myHeight = document.body.clientHeight;
  }
  return [myWidth, myHeight];
}

//-->
