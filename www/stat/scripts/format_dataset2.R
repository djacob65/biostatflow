#NFAC : Number of factor
#SEP  : Separator
#OUTMATFILE <- 'data0.csv'
#OUTFACFILE <- 'factor0.csv'

options(digits=15)

# Read the imput matrix file
if (USE_DT==1) {
   suppressMessages(library(data.table))
   InputMat<-fread("input.dat", dec=".",sep=SEP, header=T, verbose=F, showProgress=F, data.table=F )
} else {
   InputMat<-read.delim("input.dat",as.is=TRUE,dec=".",sep=SEP,comment.char="#",header=T)
}

tmpMat <- InputMat

dataOutFact <- NULL
dataOutMat <- NULL

#Samples in rows
dataOutFact <- tmpMat[,c(1:(NFAC+1))]

if (NFAC>0)
   tmpMat <- tmpMat[,-2]
if (NFAC>1)
   tmpMat <- tmpMat[,-2]
dataOutMat <- tmpMat

write.table(dataOutMat,file=OUTMATFILE,append=FALSE,row.names=F,col.names=T,sep=SEP,,dec='.')

write.table(dataOutFact,file=OUTFACFILE,append=FALSE,row.names=F,col.names=T,sep=SEP,,dec='.')

cat("Elapsed time (s)= ",proc.time()[3],' ... ')
