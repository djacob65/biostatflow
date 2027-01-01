#======================================================#
# parser_xml_help | Version: 1.0 - September 17th 2010 #
#======================================================#
# Author: Laurent Gil (CBiB)                           #
#======================================================#
# Parse a XML help file from the bswf/processors/doc/  #
# directory and formats its content in HTML            #
# /!\ Uses the XML schema : ./xml_help.xsd               #
#======================================================#

my $PROG_DIR;
BEGIN
{
        $PROG_DIR = $0;
        $PROG_DIR =~ s/[^\/]+$//;
        if ( $PROG_DIR !~ /^\s*\// )
        {
                $CUR_DIR = `pwd`;
                chomp($CUR_DIR);
                $CUR_DIR =~ s/\/+\s*$//;
                $PROG_DIR =~ s/\.\/*$//;
                $PROG_DIR = "$CUR_DIR/$PROG_DIR";
        }
        $PROG_DIR =~ s/\/+\s*$//;
}
use lib "$PROG_DIR";
use strict;
use XML::LibXML;


###############
# XML Parsing #
###############

my $xmlfile = shift;

my $schema_file = "$PROG_DIR/xml_help.xsd";


my $parser = XML::LibXML->new();
my $doc = $parser->parse_file($xmlfile);


# XML schema validation
my $schema = XML::LibXML::Schema->new(location => $schema_file);
eval { $schema->validate($doc); };
if ($@) { print "The XML help file is not valid.";exit; }
 

my $analysis = $doc->getElementsByTagName('analysis')->[0];

# Analysis name
my $aname = $analysis->getAttribute('name');

# Analysis description
my $description = $analysis->getElementsByTagName('description')->[0]->textContent;
   $description =~ s/\[([^\|]+)\|(http[^\]]+)\]/<a href="$2" target="_blank">$1<\/a>/g;
   $description =~ s/_NL_/<BR>/g;

# Description of the analysis settings
my $html_helptable = "";
if ($analysis->findnodes('helptable/setting')) {
   my @settings = $analysis->getElementsByTagName('setting');
   my $html_table = '';
   foreach my $setting (@settings) {
       my $field   = $setting->getElementsByTagName('field')->[0]->textContent;
       my $desc    = $setting->getElementsByTagName('desc')->[0]->textContent;
          $desc    =~ s/\[([^\|]+)\|(http[^\]]+)\]/<a href="$2" target="_blank">$1<\/a>/g;
          $desc    =~ s/_NL_/<BR>/g;
       my $example = $setting->getElementsByTagName('example')->[0]->textContent;
       
       # Checks if a list of items is defined
       my @example_list = split(/;/, $example);
       my $len = @example_list;
       if ($len>1) {
           $example = '<ul>';
           foreach my $item (@example_list) {
               $example .= "<li>$item</li>";
           }
           $example .= "</ul>";
       }
       $html_table .= "
                   <tr>
                       <td id='col1'>$field</td>
                       <td>$desc</td>
                       <td>$example</td>
                     </tr>";
   }
   $html_helptable = "
        <tr><td class='x2dbi_helpline'>Description of the $aname form</td></tr>
        <tr><td><br></td></tr>
        <tr><td>
            <table class='x2dbi_helptable'>
                <tr><th>Field</th><th>Description</th><th>Example/Choice</th></tr>
                $html_table
            </table>
        </td></tr>
        <tr><td><br></td></tr>";
}

#############
# HTML Code #
#############
my $html = "
    <table width='100%'>
        <tr><td class='x2dbi_helpline'>Description of the $aname analysis</td></tr>
        <tr><td><br></td></tr>
        <tr><td>$description</td></tr>
        <tr><td><br><br></td></tr>
        $html_helptable
    </table>";

print $html;
