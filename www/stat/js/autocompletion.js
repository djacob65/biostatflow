// Return an xmlHttpRequest object.
// Method compatible with all browsers (IE/Firefox/Opera)
function getXMLHTTP(){
  var xhr=null;
  if(window.XMLHttpRequest) // Firefox et autres
  xhr = new XMLHttpRequest();
  else if(window.ActiveXObject){ // Internet Explorer
    try {
      xhr = new ActiveXObject("Msxml2.XMLHTTP");
    } catch (e) {
      try {
        xhr = new ActiveXObject("Microsoft.XMLHTTP");
      } catch (e1) {
        xhr = null;
      }
    }
  }
  else { // XMLHttpRequest are not supported by your browser
    alert("The XMLHttpRequest objects are not supported by your browser...");
  }
  return xhr;
}


var _inputField=null; // text field object
var _inputParam=null; // dataset name + attribute name (in the url parameter format)
var _inputOldParam=null; // dataset name + attribute name (in the url parameter format)

var _xmlHttp = null; // The xmlHttpRequest object used to contact the server.
var _adresseRecherche = "autocompletion" // Name of the php file to get the list of results

function initAutoComplete(field,param,prog){
  _inputField=field;
  _inputParam=param;
  _inputField.autocomplete="off";
  createAutocompletionDiv();
  if (prog) _adresseRecherche = prog;
  
  _currentInputFieldValue=_inputField.value;
  _oldInputFieldValue=_currentInputFieldValue;
  document.onkeydown=onKeyDownHandler;
  _inputField.onkeyup=onKeyUpHandler;
  _inputField.onblur=onBlurHandler;
  window.onresize=onResizeHandler;
  // First launch of the function in 200 milliseconds
  setTimeout("mainLoop()",200)
}


var _oldInputFieldValue="";     // previous value of tthe text field
var _currentInputFieldValue=""; // current value of tthe text field

// Permanent loop in order to suggest new results, following a change in the text field
function mainLoop(){
  if(_oldInputFieldValue!=_currentInputFieldValue){
    var valeur=escapeURI(_currentInputFieldValue);
    /*var suggestions=_resultCache[_currentInputFieldValue];
    if(suggestions){ // the result is already into the cache
      formattingResults(valeur,suggestions)
    }else{
      callSuggestions(valeur) // distant call
    }*/
    
    callSuggestions(valeur) // distant call
    _inputField.focus()
  }
  _oldInputFieldValue=_currentInputFieldValue;
  setTimeout("mainLoop()",200); // The function will be relaunched in 200 milliseconds
  return true
}

// Escapes special characters
function escapeURI(La){
  if(encodeURIComponent) {
    return encodeURIComponent(La);
  }
  if(escape) {
    return escape(La)
  }
}

// Return the suggested results
function callSuggestions(valeur){
  if(_xmlHttp&&_xmlHttp.readyState!=0){
    _xmlHttp.abort()
  }
  _xmlHttp=getXMLHTTP();
  if(_xmlHttp){
    // Call the distant url
    _xmlHttp.open("GET",url+'?func='+_adresseRecherche+'&begin='+valeur+_inputParam,true);
    _xmlHttp.onreadystatechange=function() {
     if(_xmlHttp.readyState==4&&_xmlHttp.responseXML) {
        var liste = parseXmlSuggestions(_xmlHttp.responseXML)
        formattingResults(valeur,liste)
      }
    };
    // send the request
    _xmlHttp.send(null)
  }
}

// Transforms a XML in array
function parseXmlSuggestions(xmlDoc) {
  var options = xmlDoc.getElementsByTagName('option');
  var optionsListe = new Array();
  for (var i=0; i < options.length; ++i) {
    optionsListe.push(options[i].firstChild.data);
  }
  return optionsListe;
}

//Insert a CSS rule and its name
function insertCSS(cname,rule){
  if (document.styleSheets) {
    var I=document.styleSheets[0];
    if(I.addRule){ // IE method
      I.addRule(cname,rule)
    }else if(I.insertRule){ // DOM method
      I.insertRule(cname+" { "+rule+" }",I.cssRules.length)
    }
  }
}

function initStyle(){
  var AutoCompleteDivListeStyle="font-size: 13px; font-family: arial,sans-serif; word-wrap:break-word; ";
  var AutoCompleteDivStyle="display: block; padding-left: 3; padding-right: 3; height: 16px; overflow: hidden; background-color: white;";
  var AutoCompleteDivActStyle="background-color: #3366cc; color: white ! important; ";
  insertCSS(".AutoCompleteDivListeStyle",AutoCompleteDivListeStyle);
  insertCSS(".AutoCompleteDiv",AutoCompleteDivStyle);
  insertCSS(".AutoCompleteDivAct",AutoCompleteDivActStyle);
}

function setStyleForElement(c,name){
  c.className=name;
}

// Processes the left shift
function calculateOffsetLeft(r){
  return calculateOffset(r,"offsetLeft")
}

// Processes the vertical shift
function calculateOffsetTop(r){
  return calculateOffset(r,"offsetTop")
}

function calculateOffset(r,attr){
  var kb=0;
  while(r){
    kb+=r[attr];
    r=r.offsetParent
  }
  return kb
}

// Processes the width of the field
function calculateWidth(){
  return _inputField.offsetWidth-2*1
}

function setCompleteDivSize(){
  if(_completeDiv){
    _completeDiv.style.left=calculateOffsetLeft(_inputField)+"px";
    _completeDiv.style.top=calculateOffsetTop(_inputField)+_inputField.offsetHeight-1+"px";
    _completeDiv.style.width=calculateWidth()+"px"
  }
}

function createAutocompletionDiv() {
    // The div has already been built
    if (document.getElementById('completeDiv')){
        _completeDiv=document.getElementById('completeDiv');
        if (_oldInputFieldValue!=_currentInputFieldValue) {
            emptyingCompleteDiv();
        }
    }
    // The div does not exist yet
    else {
          initStyle();
          _completeDiv=document.createElement("DIV");
          _completeDiv.id="completeDiv";
          var borderLeftRight=1;
          var borderTopBottom=1;
          _completeDiv.style.borderRight="black "+borderLeftRight+"px solid";
          _completeDiv.style.borderLeft="black "+borderLeftRight+"px solid";
          _completeDiv.style.borderTop="black "+borderTopBottom+"px solid";
          _completeDiv.style.borderBottom="black "+borderTopBottom+"px solid";
          _completeDiv.style.zIndex="1";
          _completeDiv.style.paddingRight="0";
          _completeDiv.style.paddingLeft="5";
          _completeDiv.style.paddingTop="0";
          _completeDiv.style.paddingBottom="0";
          setCompleteDivSize();
          _completeDiv.style.visibility="hidden";
          _completeDiv.style.position="absolute";
          _completeDiv.style.backgroundColor="white";
          _completeDiv.style.cursor="default";
          document.body.appendChild(_completeDiv);
          setStyleForElement(_completeDiv,"AutoCompleteDivListeStyle");
    }
}

function formattingResults(valeur, liste){
  emptyingCompleteDiv()
    
  // formats the suggestions
  for(var f=0; f<liste.length; ++f){
    var newDiv=document.createElement("DIV");
    newDiv.onmousedown=divOnMouseDown;
    newDiv.onmouseover=divOnMouseOver;
    newDiv.onmouseout=divOnMouseOut;
    setStyleForElement(newDiv,"AutoCompleteDiv");
    var newSpan=document.createElement("SPAN");
    newSpan.innerHTML=liste[f]; // le texte de la suggestion
    newDiv.appendChild(newSpan);
    _completeDiv.appendChild(newDiv)
  }
  PressAction();
  if(_completeDivRows>0) {
    _completeDiv.height=16*_completeDivRows+4;
  } else {
    hideCompleteDiv();
  }

}


////////////////////////////////////
//  Management/handler of events  //
////////////////////////////////////

var _lastKeyCode=null;

// Handler for the onkeydown event on the document
var onKeyDownHandler=function(event){
  // Access to the IE / Firefox compatible event
  if(!event&&window.event) {
    event=window.event;
  }
  // Records the key code that triggered the event
  if(event) {
    _lastKeyCode=event.keyCode;
  }
}

var _eventKeycode = null;

// Handler for the onkeyup event on the text field
var onKeyUpHandler=function(event){
  // Access to the IE / Firefox compatible event
  if(!event&&window.event) {
    event=window.event;
  }
  _eventKeycode=event.keyCode;
  // In case of up key (38) or down key (40)
  if(_eventKeycode==40||_eventKeycode==38) {
    // Allows the blur of the field (process in onblur)
    blurThenGetFocus();
  }

  // Size of the selection
  var N=rangeSize(_inputField);
  // Text size before selection (selection = autocompletion suggestion)
  var v=beforeRangeSize(_inputField);
  // Content of the text file
  var V=_inputField.value;
  if(_eventKeycode!=0){
    if(N>0&&v!=-1) {
      // Get only the text field filled by the user
      V=V.substring(0,v);
    }
    // 13 = Enter key, 9 = Tab key
    if(_eventKeycode==13||_eventKeycode==3||_eventKeycode==9){
      var d=_inputField;
      // All the text field is displayed, without the selection
      if(_inputField.createTextRange){
        var t=_inputField.createTextRange();
        t.moveStart("character",_inputField.value.length);
        _inputField.select()
      } else if (d.setSelectionRange){
        _inputField.setSelectionRange(_inputField.value.length,_inputField.value.length)
      }
    } else {
      // Forces the not selected field to be enlarged, if it cannot be enlarged before.
      if(_inputField.value!=V) {
        _inputField.value=V
      }
  }
  // If the key is neither up key nor down key, the user value field is stored
  if(_eventKeycode!=40&&_eventKeycode!=38) {
    // The current field is not modified if the key is key Up or key Down
      _currentInputFieldValue=V;
  }
  if(handleCursorUpDownEnter(_eventKeycode)&&_eventKeycode!=0) {
    // If the pressed key is different than Up/Down/Enter
    PressAction();
  }
  }
}


// Change the selected suggestion.
// This method manages the keys up, down and enter.
function handleCursorUpDownEnter(eventCode){
  if(eventCode==40){
    highlightNewValue(_highlightedSuggestionIndex+1);
    return false
  }else if(eventCode==38){
    highlightNewValue(_highlightedSuggestionIndex-1);
    return false
  }else if(eventCode==13||eventCode==3||eventCode==9){;
    return false
  }
  return true
}

var _completeDivRows = 0;
var _completeDivDivList = null;
var _highlightedSuggestionIndex = -1;
var _highlightedSuggestionDiv = null;

// Manages a pressed key different than the keys up, down or enter.
function PressAction(){
  _highlightedSuggestionIndex=-1;
  var suggestionList=_completeDiv.getElementsByTagName("div");
  var suggestionLength=suggestionList.length;
  // Stores previous value
  // Quantity of completions matching with the user value. 
  _completeDivRows=suggestionLength;
  // Completion possibilities
  _completeDivDivList=suggestionList;
  // If the field is empty, the completion possibilities are hidden
  if(_currentInputFieldValue==""||suggestionLength==0){
    hideCompleteDiv()
  }else{
    showCompleteDiv()
  }
  var isfound=false;
  // If the field is not empty
  if(_currentInputFieldValue.length>0){
    var indice;
    // T is true if the user input corresponds with the beginning of at least one entry in the list of suggestions
    for(indice=0; indice<suggestionLength; indice++){
      if(getSuggestion(suggestionList.item(indice)).toUpperCase().indexOf(_currentInputFieldValue.toUpperCase())==0) {
        isfound=true;
        break
      }
    }
  }
  // All the suggestions are deselected
  for(var i=0; i<suggestionLength; i++) {
    setStyleForElement(suggestionList.item(i),"AutoCompleteDiv");
  }
  // If the user input (n) is the beginning of a suggestion (n-1), the suggestion is selected.
  if(isfound){
    _highlightedSuggestionIndex=indice;
    _highlightedSuggestionDiv=suggestionList.item(_highlightedSuggestionIndex);
  }else{
    _highlightedSuggestionIndex=-1;
    _highlightedSuggestionDiv=null
  }
  var delSelection=false;
  switch(_eventKeycode){
    // cursor left, cursor right, page up, page down, others??
    case 8:
    case 33:
    case 34:
    case 35:
    case 35:
    case 36:
    case 37:
    case 39:
    case 45:
    case 46:
      // The suggestion is deleted from the user text field
      delSelection=true;
      break;
    default:
      break
  }
  // If a suggestion (n-1) is selected
  if(!delSelection&&_highlightedSuggestionDiv){
    setStyleForElement(_highlightedSuggestionDiv,"AutoCompleteDivAct");
    var z;
    if(isfound) {
      z=getSuggestion(_highlightedSuggestionDiv).substr(0);
    } else {
      z=_currentInputFieldValue;
    }
    if(z!=_inputField.value){
      if(_inputField.value!=_currentInputFieldValue) {
        return;
      }
      // If ranges can be created in the document
      if(_inputField.createTextRange||_inputField.setSelectionRange) {
        _inputField.value=z;
      }
      // The end of the suggestion is selected
      if(_inputField.createTextRange){
        var t=_inputField.createTextRange();
        t.moveStart("character",_currentInputFieldValue.length);
        t.select()
      }else if(_inputField.setSelectionRange){
        _inputField.setSelectionRange(_currentInputFieldValue.length,_inputField.value.length)
      }
    }
  }else{
    // Else, no suggestion is selected
    _highlightedSuggestionIndex=-1;
  }
}

var _cursorUpDownPressed = null;

// Allows to blur the text field after the up/down key has been pressed
// The focus is recovered after treatment (through the timeout).
function blurThenGetFocus(){
  _cursorUpDownPressed=true;
  _inputField.blur();
  hideCompleteDiv();
  setTimeout("_inputField.focus();",10);
  return
}

// Size of the selection in the input field
function rangeSize(n){
  var N=-1;
  if(n.createTextRange){
    var fa=document.selection.createRange().duplicate();
    N=fa.text.length
  }else if(n.setSelectionRange){
    N=n.selectionEnd-n.selectionStart
  }
  return N
}

// Size of the input field not selected 
function beforeRangeSize(n){
  var v=0;
  if(n.createTextRange){
    var fa=document.selection.createRange().duplicate();
    fa.moveEnd("textedit",1);
    v=n.value.length-fa.text.length
  }else if(n.setSelectionRange){
    v=n.selectionStart
  }else{
    v=-1
  }
  return v
}

// Place the cursor at the end of the field
function cursorAfterValue(n){
  if(n.createTextRange){
    var t=n.createTextRange();
    t.moveStart("character",n.value.length);
    t.select()
  } else if(n.setSelectionRange) {
    n.setSelectionRange(n.value.length,n.value.length)
  }
}


// Return the value of the text possibility contained into a div (list of suggestions)
function getSuggestion(oneDiv){
  if(!oneDiv) {
    return null;
  }
  return trimCR(oneDiv.getElementsByTagName('span')[0].firstChild.data)
}

// Deletes carriage return and line feed from a string
function trimCR(chaine){
  for(var f=0,nChaine="",zb="\n\r"; f<chaine.length; f++) {
    if (zb.indexOf(chaine.charAt(f))==-1) {
      nChaine+=chaine.charAt(f);
    }
  }
  return nChaine
}

// Hides completely the list of suggestions
function hideCompleteDiv(){
  _completeDiv.style.visibility="hidden"
}

// Shows the list of suggestions
function showCompleteDiv(){
  _completeDiv.style.visibility="visible";
  setCompleteDivSize()
}

// Changes the highlighted suggestion
function highlightNewValue(C){
  if(!_completeDivDivList||_completeDivRows<=0) {
    return;
  }
  showCompleteDiv();
  if(C>=_completeDivRows){
    C=_completeDivRows-1
  }
  if(_highlightedSuggestionIndex!=-1&&C!=_highlightedSuggestionIndex){
    setStyleForElement(_highlightedSuggestionDiv,"AutoCompleteDiv");
    _highlightedSuggestionIndex=-1
  }
  if(C<0){
    _highlightedSuggestionIndex=-1;
    _inputField.focus();
    return
  }
  _highlightedSuggestionIndex=C;
  _highlightedSuggestionDiv=_completeDivDivList.item(C);
  setStyleForElement(_highlightedSuggestionDiv,"AutoCompleteDivAct");
  _inputField.value=getSuggestion(_highlightedSuggestionDiv);
}

// Handler to resize the div
var onResizeHandler=function(event){
  // Processes the size of the suggestions
  setCompleteDivSize();
}

// Handler to blur on the text field
var onBlurHandler=function(event){
  if(!_cursorUpDownPressed){
    // If the blur is not made by the up or down keys
    emptyingCompleteDiv();
    //////////////////////////////////////////////////////////////////////////////////////////
    check_and_update_filters('attributvalue'); // Update the filters temporary file (query.js)
    //////////////////////////////////////////////////////////////////////////////////////////
    
    // If the last pressed key is tab 
    if(_lastKeyCode==9){
        _inputField.focus();
          _lastKeyCode=-1
    }
  }
  _cursorUpDownPressed=false
};


// Triggered when you click on a div containing a possibility
var divOnMouseDown=function(){
  _inputField.value=getSuggestion(this);
  emptyingCompleteDiv();
};

// Triggered when the mouse passes over a div of possibility. The previous div acquires a normal style
var divOnMouseOver=function(){
  if(_highlightedSuggestionDiv) {
    setStyleForElement(_highlightedSuggestionDiv,"AutoCompleteDiv");
  }
  setStyleForElement(this,"AutoCompleteDivAct")
};

// Triggered when the mouse leaves a div of possibility. The div returns to a normal style
var divOnMouseOut = function(){
  setStyleForElement(this,"AutoCompleteDiv");
};

// Hides and empties the completeDiv
function emptyingCompleteDiv() {
    hideCompleteDiv();
    while(_completeDiv.childNodes.length>0) {
        _completeDiv.removeChild(_completeDiv.childNodes[0]);
      }
}




