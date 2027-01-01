if (LAUNCH==0) {
   print("NO SCALING");
   quit();
}
########################################################################################
## Scaling                                                                            ##
########################################################################################
## Aim: Data scaling
##
## Settings:
##      - matrix: a matrix with the variables in columns and the sample in rows.
##          The first column contains the sample names
##      - the "log" value: According to the data, people can use the logarithmic transformation.
##          If log=0: no logaritmic transformation
##          If log=2: data are transformed with log2
##          If log=10: data are transformed with log10
##      - Scaling method: Several methods can be applied to a data set. In this application, we put forward:
##          Centering
##          Zscore
##          Pareto
##          Vast
##          Range
##          Level
##          L1: (Euclidean norm)
##          L2: (Euclidean norm)
##          NULL
##
## Dependency: package "som"
## Version 1.0 - July 2010 - CC Cynthia Limery CBiB
## Version 2.0 - Oct 2010 - CC DJ CBiB
########################################################################################

############
## Script ##
############

N1MAX <- 150
N2MAX <- 300
CV <- 0

suppressMessages(require(reshape))
suppressMessages(require(ks))
suppressMessages(library(nortest))

fact1<-colFacteur[2]
fact2<-colFacteur[3]

lillie_test <- function(matrix)
{
    vec <- as.numeric(matrix)
    if (length(vec)>5000) vec <- sample(vec,5000)
    swtest<-lillie.test(vec)
    print(swtest)
}

replace_zero <- function(data)
{
    nbzero <- length(data[data==0])
    
    V <- data[!is.na(data)]
    minval <- min(abs(V[V!=0]))
    cat('minval = ',minval,"\n\n")
    if (nbzero>0) {
       if (sum(is.na(data))>0) {
           data[data==0]<- 0.01*minval
       } else {
           data[data==0]<- abs( rnorm( nbzero, 0.1*minval, 0.01*minval ) )
       }
    }
    data
}

normal<-function(LAUNCH, matrix, dataOut, TRANS, method=c("Centering","Zscore","Pareto","Vast","Range","Level","L1","L2","NULL"))
{
   repet<-factors[,1]
   coln<-colnames(factors)[1]
   colname_mat<-colnames(matrix)
   none <- (TRANS==0 && method=='NULL')
   matqq<-as.matrix(t(na.omit(t(matrix))))
   if (dim(matqq)[2]==1) GRAPH=0
   log <- if(TRANS>1) TRANS else 0
   transformname <- 'none'
   
   # Output file of some information
   OUTTXT <- sprintf("Scaling_infos.txt");
   sink(OUTTXT)

   cat('Normality Test before scaling:\n')
   lillie_test(matqq)

   OUTIMG <- "features_before";
   if (file.exists(OUTIMG)) unlink(OUTIMG);

   par(ps=2*LS)
   cexlabel=1.2*(LS-1)/5.0+0.8
   par(cex=cexlabel)

   if (GRAPH==1 && dim(matrix)[2]<N2MAX) {
       # Boxplot of compounds
       metdata <- matrix
       metdata[metdata==0]<- 0.0001*min(abs(metdata))
       rownames(metdata) <- repet
       GDD(file = OUTIMG, type = "png", width = gWIDTH, height = round(1+dim(metdata)[2]/100)*gHEIGHT)
       par(las=1,mar=c(5,6,4,2),ps=8)
       try(boxplot(metdata, main='Boxplot intensities (log scale) by Features\nbefore scaling',
               horizontal = T, xlab='\n\n\n\n\nIntensity',ylab='Features',col=c("brown2","cadetblue3")), silent=TRUE)
       par(mar=c(5,4,4,2))
       GDD.off()
   }

## Cube Root Transformation
   if (TRANS==1) {
       matrix <- replace_zero(matrix)
       matrix[! is.na(matrix) ] <-  sign(matrix[! is.na(matrix)])*abs(matrix[! is.na(matrix)])^(1/3)
       cat('transformation to cube root\n')
       transformname <- 'cube root'
   }

## LOG Transformation
   if (log==2) {
       matrix <- replace_zero(matrix)
       matrix[! is.na(matrix) ] <- log2(matrix[! is.na(matrix)])
       cat('transformation to log2\n')
       transformname <- 'log2'
   }
   if (log==10) {
       matrix <- replace_zero(matrix)
       matrix[! is.na(matrix) ] <- log10(matrix[! is.na(matrix)])
       cat('transformation to log10\n')
       transformname <- 'log10'
   }
   if (log==11) {
       matrix[! is.na(matrix) ] <- log10(matrix[! is.na(matrix)]+1)
       cat('Transformation to log10 after incrementing (+1)\n')
       transformname <- 'log10+1'
   }


## Column-wise
   if (method == "Centering")   { matrix<-scale(matrix,center=T,scale=F) }
   if (method == "Zscore")      { matrix<-scale(matrix,center=T,scale=T) }
   if (method == "Pareto")      { matrix<-apply(t(matrix), 1,function(x){(x-mean(x))/sqrt(sd(x))}) }
   if (method == "Vast")        { matrix<-apply(t(matrix), 1,function(x){(x-mean(x))*mean(x)/(sd(x)*sd(x))}) }
   if (method == "Range")       { matrix<-apply(t(matrix), 1,function(x){(x-mean(x))/(max(x)-min(x))}) }
   if (method == "Level")       { matrix<-apply(t(matrix), 1,function(x){(x-mean(x))/median(x)}) }

## Row-wise
   if (method == "L1")          { matrix<-scale(matrix,center=T,scale=F)
                                     matrix<-t(apply(matrix, 1,function(x){x/sum(x)})) }
   if (method == "L2")          { matrix<-scale(matrix,center=T,scale=F)
                                     matrix<-t(apply(matrix, 1,function(x){x/sqrt(sum(x*x))}))  }

   OUTIMG <- "features_after";
   if (file.exists(OUTIMG)) unlink(OUTIMG);
   
   if (GRAPH==1 && dim(matrix)[2]<N2MAX) {
       # Boxplot of compounds after a log transformation
       metdata <- matrix
       metdata[metdata==0]<- replace_zero(metdata)
       rownames(metdata) <- repet
       GDD(file = OUTIMG, type = "png", width = gWIDTH, height = round(1+dim(metdata)[2]/100)*gHEIGHT)
       par(las=1,mar=c(5,6,4,2),ps=8)
       try(boxplot(metdata, main=paste('Boxplot intensities by Features\nafter scaling by',method,'and transformation =',transformname),
                horizontal = T, xlab='\n\n\n\n\nIntensity',ylab='Features',col=c("brown2","cadetblue3")), silent=TRUE)
       par(mar=c(5,4,4,2))
       GDD.off()
   }

   matqq<-as.matrix(t(na.omit(t(matrix))))
   cat('Normality Test after scaling:\n')
   lillie_test(matqq)

   colnames(matrix)<-colname_mat
   matrix<-apply(matrix,2,function(x){as.numeric(x)})
   #matrix<-as.matrix(t(na.omit(t(matrix))))
   matbox<-matrix
   matrix<-data.frame(cbind(repet,matrix),check.names=F,stringsAsFactors=F)
   colnames(matrix)[1]<-coln
   if (none && file.exists(dataOut)) unlink(dataOut);
   if (!none) {
       if (USE_DT==1) {
         fwrite(matrix, file=dataOut, append=FALSE, sep=SEPCHAR,  eol="\n", na="", dec=".", row.names=FALSE, col.names=TRUE,
                nThread=getDTthreads(), showProgress=FALSE, verbose=FALSE)
       } else {
          write.table(matrix, file=dataOut, append=FALSE, row.names=F, col.names=T, sep=SEPCHAR, dec='.', quote=F)
       }
   }

   if (GRAPH==1 && dim(matrix)[1]<N1MAX) {
       # Displays the corresponding boxplot
       row.names(matbox)<-matrix[,1]
       OUTIMG <- "samples_boxplot";
       GDD(file = OUTIMG, type = "png", width = gWIDTH, height = gHEIGHT)
       try(boxplot(t(matbox),cex.axis=0.5,
            main=paste('Boxplot intensities by individual\nafter scaling by',method,'and transformation =',transformname),
            xlab='\n\n\n\n\nIndividual',ylab='Intensity',col=rainbow(dim(matrix)[1], s=0.8, v=0.75), las=2), silent=TRUE)
       GDD.off()
   }


   if (GRAPH==1) {
   
       nlayout<-3
       if (is.na(fact2)) nlayout <- nlayout-1
       matrix[,1] <- c(1:dim(matrix)[1])
       factors[,1] <- c(1:dim(matrix)[1])
       N1 <- ifelse( dim(matqq)[1] > N1MAX, N1MAX, dim(matqq)[1] )
       N2 <- ifelse( dim(matqq)[2] > N2MAX, N2MAX, dim(matqq)[2] )
       matqq_sample <- matqq[ sample(1:dim(matqq)[1],N1), sample(1:dim(matqq)[2],N2)]
   
       OUTIMG <- "scaling_QQ_KDE";
       GDD(file = OUTIMG, type = "png", width = gWIDTH, height = gHEIGHT)
       layout(matrix(1:nlayout, 1, nlayout))
       try(qqnorm(t(matqq_sample)), silent=TRUE)
       try(qqline(t(matqq_sample)), silent=TRUE)
   
       if (is.na(fact1)) {
          dataIn<-melt(matrix[,-1])
          X <- as.numeric(dataIn[,2])
          X <- X[!is.na(X)]
          h <- hpi(x=X)
          fhat <- kde(x=X, h=h)
          plot(fhat, drawpoints=TRUE, xlab='Intensity', cex=cexlabel)
          title('Kernel Density Estimation')
       }
       if (! is.na(fact1)) {
          F1 <- as.factor(factors[,fac1])
          for (i in 1:length(levels(F1))) {
             dataRows <- factors[factors[,fac1]==levels(F1)[i],1]
             ifelse (i==1, fadd<-FALSE, fadd<-TRUE)
             ifelse (length(dataRows)>1, 
                     subData <- matbox[matrix[,1] %in% dataRows,sample(1:dim(matbox)[2],N2)],
                     subData<-t(as.matrix(matbox[matrix[,1] %in% dataRows, sample(1:dim(matbox)[2],N2)])) )
             rownames(subData) <- dataRows
             dataIn<-melt(subData)
             X <- dataIn[,3]
             X <- X[!is.na(X)]
             h <- hpi(x=X)
             fhat <- kde(x=X, h=h)
             plot(fhat, drawpoints=TRUE, xlab='Intensity',col=fac.colors[[fac1]][i],add=fadd, cex=cexlabel)
          }
          legend("topright",legend=levels(F1),col=fac.colors[[fac1]],lwd=2, lty=1,horiz=FALSE, cex=cexlabel)
          title(fact1)
       }
       if (! is.na(fact2)) {
          F2 <- as.factor(factors[,fac2])
          for (i in 1:length(levels(F2))) {
             dataRows <- factors[factors[,fac2]==levels(F2)[i],1]
             ifelse (i==1, fadd<-FALSE, fadd<-TRUE)
             subData <- matbox[matrix[,1] %in% dataRows,sample(1:dim(matbox)[2],N2)]
             rownames(subData) <- dataRows
             dataIn<-melt(subData)
             X <- dataIn[,3]
             X <- X[!is.na(X)]
             h <- hpi(x=X)
             fhat <- kde(x=X, h=h)
             plot(fhat, drawpoints=TRUE, xlab='Intensity',col=fac.colors[[fac2]][i],add=fadd, cex=cexlabel)
          }
          legend("topright",legend=levels(F2),col=fac.colors[[fac2]],lwd=2, lty=1,horiz=FALSE, cex=cexlabel)
          title(fact2)
       }
   
       GDD.off()
   
   }
   sink()

}
normal_c <- cmpfun(normal)

#sink("Scaling.txt")

normal_c(LAUNCH,matrix,dataOutMat,TRANS,method)

#sink()

if (CV) {
   # Coefficient of Variation
   cvfct <- function(x) { sd(x)/mean(x) }
   # Quartile coefficient of dispersion
   QCDfct <- function(x) { q <- quantile(x); (q[4]-q[2])/(q[4]+q[2]) }
   
   dataMat<- dataInMat
   CVF1 <- NULL
   if (! is.na(fact1)) {
       F1 <- as.factor(factors[,fac1])
       for (i in 1:length(levels(F1)))
            CVF1 <- cbind( CVF1, apply(dataMat[which(factors[,fac1]==levels(F1)[i]),-1], 2, QCDfct ) )
       colnames(CVF1) <- levels(F1)
   }
   CVF2 <- NULL
   if (! is.na(fact2)) {
       F2 <- as.factor(factors[,fac2])
       for (i in 1:length(levels(F2)))
            CVF2 <- cbind( CVF2, apply(dataMat[which(factors[,fac2]==levels(F2)[i]),-1], 2, QCDfct) )
       colnames(CVF2) <- levels(F2)
   }
   OUTFILE <- "QCDbyFacLevels.txt"
   saveMat(cbind(CVF1,CVF2),OUTFILE)
   handsontable(OUTFILE)
   
    M <- as.matrix(apply(cbind(CVF1,CVF2), 2, mean))
   colnames(M) <- "QCD"

   OUTFILE <- "QCD.txt"
   saveMat(M,OUTFILE, firstlabel="Factor levels")
   handsontable(OUTFILE)

}

