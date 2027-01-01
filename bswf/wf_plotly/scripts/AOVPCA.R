## AOVPCA.R ##
if (LAUNCH==0) {
   print("NO AOVPCA");
   quit();
}
#######################################################################################
## AOVPCA                                                                      ##
#######################################################################################
## Aim: ANOVA - Principal Components Analysis
##
##
## Dependency: 
## Version 1.0 - Oct 2012 - CC Daniel Jacob CBiB
#######################################################################################

flgscale=F
if (scale==1) {
   flgscale=T
}

if (NBFAC==1) {
   cat("ERROR: Nb of factor must be equal at 2\n")
   stop()
}

# Script to replace rows of a matrix with the averages
# of their group (as identified by fac)
# Part of ChemoSpec/aovPCA
# Matthew Keinsley
# DePauw University, May 2011
avgFacLvls <- function(data, fac) {

   M <- data
   if (!length(fac) == nrow(M)){
       cat("ERROR: Length of factor must equal number of rows in matrix\n")
       stop()
   }

   lev <- levels(as.factor(fac))
   for (i in 1:length(lev)) {
      w <- which(fac  == lev[i])
      if (length(w)>1) {
         m <- M[w,] #submatrix for a given level
         avg <- colMeans(m)
         M[w,] <- rep(avg, each = length(w))
      }
   }
   return(M)
}


#  Function to conduct ANOVA-PCA per Harrington
#  as explained by Pinto
#  Matt Keinsley & Bryan Hanson
#  DePauw University, Nov. 2010 onward (completed July 2011)
aovPCA <-function(data, fac) {

# spectra must be an object of class Spectra from ChemoSpec
# fac is a vector character strings giving the names of slots in spectra

   if (missing(data)){
        cat("ERROR: No data set given\n")
        stop()
   }
   if (length(fac) > 2 ) {
       cat("ERROR: Cannot process more than 2 factors!\n")
       stop()
   }

   nf <- length(fac)

   MC <- scale(data, scale = FALSE) # mean centered

   GM <- avgFacLvls(MC,fac = as.factor(rep(1,nrow (MC)))) # grand mean

   if (nf == 1) {
        big <- list(DA = MC)
        flist <- list(fac[,1])
   }

   if (nf == 2) {
        big <- list(DA = MC, DB = MC, DAB = MC)
        flist <- list(fA = fac[,1], fB = fac[,2], fAB = interaction(fac[,1], fac[,2]))
   }

   # Subtract matrices according to Pinto/Harrington
   # Run avgFacLvls on each successive residuals matrix 
   # Number of times avgFacLvls runs depends on number of factors given

   GMR <- MC - GM # grand mean residuals
   # 1 factor aovPCA is the same as running regular PCA so issue a warning
   if (nf == 1) { warning("aovPCA is the same as regular PCA for 1 factor")}

   if (nf == 1) {
        big[[1]] <- avgFacLvls(GMR, flist[[1]])
        DAR <- GMR - big[[1]]
        LM <- list(DA = big[[1]], DPE = DAR, MC = MC)
        names(LM) <-c("Fac1", "Res.Error", "MC.Data")
   } # Harrington eqn (3)

   if (nf == 2) { 
        # Note: FacB before FacA yields identical results
        big[[1]] <- avgFacLvls(GMR, flist[[1]])
        DAR <- GMR - big[[1]]
        big[[2]] <- avgFacLvls(DAR, flist[[2]])
        DBR <- DAR - big[[2]]
        big[[3]] <- avgFacLvls(DBR, flist[[3]])
        DABR <- DBR - big [[3]]

        LM <- list(DA = big[[1]], DB = big[[2]], DAB = big[[3]], DPE = DABR, MC = MC)
        names(LM) <- c("Fac1", "Fac2", "Fac1.Fac2", "Res.Error", "MC.Data")
   }

   LM # return value

}

plotPCA <- function(apca, fac, name="") {
   flg=0
   if (fac==0) {
      groups=fac.v1
      subdata1 <- apca$Fac1.Fac2 + apca$Res.Error
      label<-name
   }
   if (fac==1) {
      groups=fac.v1
      subdata1 <- apca$Res.Error
      label<-name
   }
   if (fac==fac1) {
      groups=fac.v1
      subdata1 <- apca$Fac1 + apca$Res.Error
      label<-colnames(factors)[fac1]
   }
   if (fac==fac2) {
      groups=fac.v2
      subdata1 <- apca$Fac2 + apca$Res.Error
      flg=1
      label<-colnames(factors)[fac2]
   }

   # Scores with residuals
   pc<-prcomp(subdata1,retx=TRUE,scale=flgscale)

   # PC variances
   eigenvalues <- pc$sdev^2
   evnorm <- (100*eigenvalues/sum(eigenvalues))[1:10]
   
   g1 <- ggplot.scores(pc$x,pc1,pc2, groups=groups, EV=evnorm, main=paste0("Scores - ",label), 
                       gcolfac=fac, glabels=glabels, psize=psize, gcontour=gcontour, params=list(cellipse=cellipse) )
   g2 <- ggplot.loadings(pc$rotation,pc1,pc2, EV=evnorm, main="Loadings", gcontour=clcontour, fsize=fsize)
   ggsave_plotly_panel(sprintf("%s_%s",PROCNAME,name), g1, g2)

   g3 <- ggplot.evnorm(evnorm)
   g4 <- comp.barplot(pc$rotation,pc1,min(dim(pc$rotation)[1],20),title=paste("PC",pc1), ggplot=TRUE)

   svg(sprintf("%s_pcvars_%s.svg",PROCNAME,name), width = 14, height = 10)
   grid.arrange(g3, g4, nrow = 1)
   dev.off() 

   if (fac==fac1 || fac==fac2) {
      MAXDIM <- min(10, min( dim(subdata1)[1], dim(subdata1)[2]-1 ) )

      OUTFILE <- sprintf("%s_loadings_Fac%d.txt",PROCNAME,fac-1);
      saveMat(pc$rotation[, c(1:MAXDIM)], OUTFILE)
      handsontable(OUTFILE)
      
      OUTFILE <- sprintf("%s_scores_Fac%d.txt",PROCNAME,fac-1);
      rownames(pc$x) <- trim(factors[,1])
      saveMat(pc$x[, c(1:MAXDIM)], OUTFILE, firstlabel="Samples")
      handsontable(OUTFILE)
   }
}

if (assoc0==1 && dim(association)[1]>1) assoc1 <- 1

if (assoc1==1 && dim(association)[1]>1) {
    assoc2 <- 1
    if (assocm) {
        cat('Merge Variables in the same Cluster ...')
        matrix <- get_Clusters(matrix, MAGGLO)
        assoc2 <- 0
    }
}
cat("OK\n")

apca <- aovPCA(matrix,factors[,c(fac1,fac2)])

PROCNAME="AOVPCA";

gWIDTHm <- gWIDTH * 2
gHEIGHTm <- gHEIGHT * 2

plotPCA(apca,fac1,"Fac1")
plotPCA(apca,fac2,"Fac2")

lblfac1<-factors[,fac1]
interact <- as.matrix(interaction(factors[,fac1], factors[,fac2]))
factors[,fac1] <- interact
fac.v1 <- as.factor(factors[,fac1]);
plotPCA(apca,0,"Interaction")

ellipse<-F
plotPCA(apca,1,"Residuals")

#-- Begin Residuals ---
if (resplot==1) {

   suppressMessages(require(reshape))
   suppressMessages(require(ks))

   par(ps=2*LS)
   par(cex=1)
   cexlabel=1.2*(LS-1)/5.0+0.8

   N1MAX <- 150
   N2MAX <- 300
   Res <- as.matrix(t(na.omit(t(apca$Res.Error))))
   N1 <- ifelse( dim(Res)[1] > N1MAX, N1MAX, dim(Res)[1] )
   N2 <- ifelse( dim(Res)[2] > N2MAX, N2MAX, dim(Res)[2] )
   Res_sample <- Res[ sample(1:dim(Res)[1],N1), sample(1:dim(Res)[2],N2)]

   OUTIMG <- "Residuals_QQ_KDE";
   GDD(file = OUTIMG, type = "png", width = gWIDTH, height = gHEIGHT)
   nlayout<-3
   layout(matrix(1:nlayout, 1, nlayout))
   try(qqnorm(t(Res_sample)), silent=TRUE)
   try(qqline(t(Res_sample)), silent=TRUE)

   F1 <- as.factor(factors[,fac1])
   for (i in 1:length(levels(F1))) {
      dataRows <- factors[factors[,fac1]==levels(F1)[i],1]
      ifelse (i==1, fadd<-FALSE, fadd<-TRUE)
      ifelse (length(dataRows)>1, 
              subData <- Res[rownames(Res) %in% dataRows,sample(1:dim(Res)[2],N2)],
              subData<-t(as.matrix(Res[rownames(Res) %in% dataRows,sample(1:dim(Res)[2],N2)])) )
      rownames(subData) <- dataRows
      dataIn<-melt(subData)
      h <- hpi(x=dataIn[,3])
      fhat <- kde(x=dataIn[,3], h=h)
      plot(fhat, drawpoints=TRUE, xlab='Intensity',col=fac.colors[[fac1]][i],add=fadd, cex=cexlabel)
   }
   legend("topright",legend=levels(F1),col=fac.colors[[fac1]],lwd=2, lty=1,horiz=FALSE, cex=cexlabel)
   title(colFacteur[fac1])

   F2 <- as.factor(factors[,fac2])
   for (i in 1:length(levels(F2))) {
      dataRows <- factors[factors[,fac2]==levels(F2)[i],1]
      ifelse (i==1, fadd<-FALSE, fadd<-TRUE)
      subData <- Res[rownames(Res) %in% dataRows,sample(1:dim(Res)[2],N2)]
      rownames(subData) <- dataRows
      dataIn<-melt(subData)
      h <- hpi(x=dataIn[,3])
      fhat <- kde(x=dataIn[,3], h=h)
      plot(fhat, drawpoints=TRUE, xlab='Intensity',col=fac.colors[[fac2]][i],add=fadd, cex=cexlabel)
   }
   legend("topright",legend=levels(F2),col=fac.colors[[fac2]],lwd=2, lty=1,horiz=FALSE, cex=cexlabel)
   title(colFacteur[fac2])

   GDD.off()
}
#-- End Residuals ---
