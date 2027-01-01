########################################################################################
## SPLIT                                                                             ##
########################################################################################
## Aim: Split Factor columns to generate new (true experimental) factor columns
##
## Settings:
##      - LAUNCH: boolean (if LAUNCH=0 the missing values treatment of is not done)
##      - Factor1/Factor2/Individu: select the column to split, which will replace it
##      - SEP: the separator
##      - N° FIELDS: List of fields separated by a comma, which will be retained
##
## Version 1.0 - Oct 2010 - DJ CBiB ##
########################################################################################

SPLIT<-0

split<-function(data,col,field,sep)
{
   special_chars = c(".","-")
   if (sep %in% special_chars) sep <- paste('\\',sep,sep='')
   L<-strsplit(data[,col],sep)
   V<-0
   for (i in 1:length(L) ) V[i]<-paste(as.vector(unlist(L[i])[field]), collapse="_")
   data[,col] <- V
   return(data[,col])
}

matrix <- dataInMat
matrix[,1] <- trim(dataInMat[,1])
factors <- dataInFact
factors[,1] <- matrix[,1]


# Split Factor names
if (length(FIELD1)>0 || length(FIELD2)>0) {
   if (length(FIELD1)>0) {
      if (NFAC1>0)
         factors[,fac1] <- split(dataInFact,NFAC1+1,FIELD1,SEP1)
      else
         factors[,fac1] <- split(matrix,1,FIELD1,SEP1)
   }
   if (length(FIELD2)>0) {
      if (NFAC2>0)
         factors[,fac2] <- split(dataInFact,NFAC2+1,FIELD2,SEP2)
      else
         factors[,fac2] <- split(matrix,1,FIELD2,SEP2)
   }
   SPLIT<-1
}

# Split Sample names
if (length(FIELD3)>0) {
   if (NREP>2) {
      matrix[,1] <- trim(split(matrix,1,FIELD3,SEP3))
   }
   else {
     matrix[,1] <- trim(split(dataInFact,NREP+1,FIELD3,SEP3))
   }
   factors[,1] <- matrix[,1]
   SPLIT<-1
}

# Split Variable names
if (length(FIELD4)>0 && nchar(SEP4)>0) {
   if (SEP4=='-') SEP4="."
   special_chars = "."
   if (SEP4 %in% special_chars) SEP4 <- paste('\\',SEP4,sep='')
   L<-strsplit(colnames(matrix)[-1],SEP4)
   V<-0
   for (i in 1:length(L) ) V[i]<-paste(as.vector(unlist(L[i])[FIELD4]), collapse="_")
   colnames(matrix)[-1] <- V
   SPLIT<-1
}

# Rename Samples
if (nchar(NAME3)>1) {
   colnames(factors)[1] <- NAME3
   colnames(matrix)[1] <- NAME3
   SPLIT<-1
}

# Rename Factors
if (nchar(NAME1)>1)  {
   colnames(factors)[fac1] <- NAME1
   SPLIT<-1
}
if (nchar(NAME2)>1) {
   colnames(factors)[fac2] <- NAME2
   SPLIT<-1
}

if (SPLIT) {
   OUTFACT <- sprintf("factors_%d.csv",STEP);
   if (USE_DT==1) {
      fwrite(matrix, file=dataOutMat, append=FALSE, sep=SEPCHAR,  eol="\n", na="", dec=".", row.names=FALSE, col.names=TRUE,
                nThread=getDTthreads(), showProgress=FALSE, verbose=FALSE)
      fwrite(factors, file=dataOutFact, append=FALSE, sep=SEPCHAR,  eol="\n", na="", dec=".", row.names=FALSE, col.names=TRUE,
                nThread=getDTthreads(), showProgress=FALSE, verbose=FALSE)
      fwrite(factors, file=OUTFACT, append=FALSE, sep=SEPCHAR,  eol="\n", na="", dec=".", row.names=FALSE, col.names=TRUE,
                nThread=getDTthreads(), showProgress=FALSE, verbose=FALSE)
   } else {
      write.table(matrix,dataOutMat,row.names=F,sep=SEPCHAR,dec='.',quote=F)
      write.table(factors,dataOutFact,row.names=F,sep=SEPCHAR,dec='.',quote=F)
      write.table(factors,OUTFACT,row.names=F,sep=SEPCHAR,dec='.',quote=F)
   }


}
