########################################################################################
## Filters
########################################################################################
## Aim: Apply conditional filtering on 'factors' and 'individual' attributes 
##
## Settings:
##      - LAUNCH: boolean (if LAUNCH=0 the treatment will not be done)
##      - Factor1/Factor2/Individu: select the column to apply the filter
##
## Version 1.0 - April 2013 - DJ INRA ##
########################################################################################

FILTER1 <- 0
FILTER2 <- 0

condexpr<-function(condval, op)
{
   condval <- gsub("\\.","\\\\.", condval)
   if (regexpr(',',condval)>0) {
      if (op==0)
          condval <- paste('(',gsub(',','|',condval),')',sep="")
      else
          condval <- paste('(',gsub(',','.*',condval),')',sep="")
   }
   condval
}

filter<-function(dataInFact,col,neg,cond,condval, op)
{
   RegExp <- condexpr(condval,op)
   if (cond==1) RegExp <- paste(RegExp,"$", sep="")
   sel <- dataInFact[grep(RegExp,dataInFact[,col],invert=neg,fixed=F),1]
   return(sel)
}

matrix <- dataInMat
matrix[,1] <- trim(dataInMat[,1])
factors <- dataInFact
factors[,1] <- matrix[,1]
NBFAC<- dim(factors)[2]-1

# Factor1
if (nchar(VAL1)>0 ) {
    sel <- filter(dataInFact,fac1,NEG1,COND1,VAL1,OP1)
    matrix <- matrix[matrix[,1] %in% sel,]
    dataInFact <- dataInFact[dataInFact[,1] %in% sel,]
print(dim(matrix))
print(dim(dataInFact))
    FILTER1 <- 1
    FILTER2 <- 1
}

# Factor2
if (nchar(VAL2)>0 ) {
    sel <- filter(dataInFact,fac2,NEG2,COND2,VAL2,OP2)
    matrix <- matrix[matrix[,1] %in% sel,]
    dataInFact <- dataInFact[dataInFact[,1] %in% sel,]
print(dim(matrix))
print(dim(dataInFact))
    FILTER1 <- 1
    FILTER2 <- 1
}

# Samplenames
if (nchar(VAL3)>0 ) {
    sel <- filter(dataInFact,1,NEG3,COND3,VAL3,OP3)
    matrix <- matrix[matrix[,1] %in% sel,]
    dataInFact <- dataInFact[dataInFact[,1] %in% sel,]
print(dim(matrix))
print(dim(dataInFact))
    FILTER1 <- 1
    FILTER2 <- 1
}

# Variables
if (nchar(VAL4)>0) {
    VAL4 <- condexpr(VAL4,OP4)
    if (NEG4) {
       matrix <- matrix[,grep(VAL4,colnames(matrix),invert=T,fixed=COND4)]
    } else {
       M <- cbind(matrix[,1],matrix[,grep(VAL4,colnames(matrix))])
       colnames(M) <- colnames(matrix)[c(1,grep(VAL4,colnames(matrix)))]
       matrix <- M
    }
print(dim(matrix))
    FILTER1 <- 1
}

# Factors and/or Samplenames 
if (FILTER1) {
   if (USE_DT==1) {
      fwrite(matrix, file=dataOutMat, append=FALSE, sep=SEPCHAR,  eol="\n", na="", dec=".", row.names=FALSE, col.names=TRUE,
                nThread=getDTthreads(), showProgress=FALSE, verbose=FALSE)
   } else {
       write.table(matrix,dataOutMat,row.names=F,sep=SEPCHAR,dec='.',quote=F)
   }
}

# Variables and/or Samplenames 
if (FILTER2) {
   OUTFACT <- sprintf("factors_%d.%s",STEP,SEPEXT)
   if (USE_DT==1) {
      fwrite(dataInFact, file=dataOutFact, append=FALSE, sep=SEPCHAR,  eol="\n", na="", dec=".", row.names=FALSE, col.names=TRUE,
                nThread=getDTthreads(), showProgress=FALSE, verbose=FALSE)
      fwrite(dataInFact, file=OUTFACT, append=FALSE, sep=SEPCHAR,  eol="\n", na="", dec=".", row.names=FALSE, col.names=TRUE,
                nThread=getDTthreads(), showProgress=FALSE, verbose=FALSE)
   } else {
      write.table(dataInFact,dataOutFact,row.names=F,sep=SEPCHAR,dec='.',quote=F)
      write.table(dataInFact,OUTFACT,row.names=F,sep=SEPCHAR,dec='.',quote=F)
   }
}
