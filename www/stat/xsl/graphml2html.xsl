<?xml version="1.0"?>
<xsl:output method="html" encoding="iso-8859-1"
            doctype-public="-//W3C//DTD XHTML 1.0 Transitional//EN"
            doctype-system="http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd"
            indent="yes" />

<xsl:key name="node" match="node" use="@id"/>

<xsl:template match="desc|key|data"/>

<xsl:template match="/graphml/graph">
    <xsl:apply-templates select="edge"/>
    <xsl:apply-templates select="node"/>
</xsl:template>

<xsl:template match="node">
  <br/><strong><xsl:text>Node</xsl:text></strong><br/>
  <xsl:value-of select="@key"/>
</xsl:template>

<xsl:template match="edge">
</xsl:template>

</xsl:stylesheet>
