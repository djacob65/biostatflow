if (LAUNCH==0) {
   print("NO ICA");
   quit();
}
#######################################################################################
## ICA 
########################################################################################
## Aim: Independant Component Analysis
##
## 		- LAUNCH: boolean (if LAUNCH=0 the treatment is not done)
##
## Dependency: fastICA, moments
## Version 1.0 - Oct 2010 - CC Daniel Jacob CBiB
########################################################################################

suppressMessages(library(JADE))
suppressMessages(library(moments))

Kurtosis_order <- F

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

X<-as.matrix(matrix)

if (!exists("NBC")) NBC <- 2
if (abs(NBC)>10) nbc <- 10 else nbc <- abs(NBC) 

out.ica <- JADE(X, nbc, maxiter = 200)

S <- out.ica$S
M <- t(X)%*%S
colnames(S)<-colnames(M)<-paste("IC", 1:nbc,sep="")

KS <- kurtosis(S)
KSord <- order(KS,decreasing = Kurtosis_order)

PROCNAME="JADE";

# Explained variances
evnorm <- simplify2array(lapply(1:NBC, function(i) { 100*sum(cor(S[,i],X)^2)/dim(X)[2] } ))
names(evnorm) <- lapply(c(1:NBC), function(x) paste("IC",x))

if (NBC>2 && fplot3d==1) {

   pc1 <- KSord[1]
   pc2 <- KSord[2]
   pc3 <- KSord[3]

   plot3D.scores(S[, c(pc1,pc2,pc3)], evnorm, fac1, ps=f3dps, PROCNAME, prefix='IC')

   if (NBFAC>1) plot3D.scores(S, evnorm, fac2, ps=f3dps, PROCNAME, prefix='IC')

   plot3D.loadings(M[, c(pc1,pc2,pc3)], evnorm, ps=f3dps, PROCNAME, prefix='IC')
}

OUTFILE <- sprintf("%s_loadings.txt",PROCNAME);
saveMat(M, OUTFILE)
handsontable(OUTFILE)

OUTFILE <- sprintf("%s_scores.txt",PROCNAME);
saveMat(S, OUTFILE, firstlabel="Samples")
handsontable(OUTFILE)

OUTFILE <- sprintf("%s_kurtosis.txt",PROCNAME);
KSout <- as.matrix(KS)
rownames(KSout) <- c(1:nbc)
colnames(KSout) <- 'Kurtosis'
saveMat(KSout, OUTFILE, firstlabel="Components")
handsontable(OUTFILE)

GDD(sprintf("%s_evnorm",PROCNAME), type="svg")
ggplot.evnorm(evnorm)
GDD.off() 

GDD(sprintf("%s-kurtosis",PROCNAME), type="svg")
ggplot.evnorm(KS[KSord], ylab="Kurtosis")
GDD.off() 

plot_panel <- function(c1, c2) {
   if (NBFAC>1) {
      g1 <- ggplot.scores(S,c1,c2, groups=fac.v1, EV=evnorm, main=paste0("Scores - ",colFacteur[fac1]), 
                          gcolfac=2, glabels=glabels, psize=psize, gcontour=gcontour, params=list(cellipse=cellipse) )
      g2 <- ggplot.scores(S,c1,c2, groups=fac.v2, EV=evnorm, main=paste0("Scores - ",colFacteur[fac2]),
                          gcolfac=3, glabels=glabels, psize=psize, gcontour=gcontour, params=list(cellipse=cellipse) )
      ggsave_plotly_panel(sprintf("%s-scores_%d-%d",PROCNAME,c1,c2), g1, g2)

      g3 <- ggplot.loadings(M,c1,c2, EV=evnorm, main="Loadings", gcontour=clcontour, fsize=fsize)
      ggsave_plotly(sprintf("%s-loadings_%d-%d.html",PROCNAME,c1,c2), g3)

   } else {
      g1 <- ggplot.scores(S,c1,c2, groups=fac.v1, EV=evnorm, main=paste0("Scores - ",colFacteur[fac1]), 
                          gcolfac=2, glabels=glabels, psize=psize, gcontour=gcontour, params=list(cellipse=cellipse) )
      g2 <- ggplot.loadings(M,c1,c2, EV=evnorm, main="Loadings", gcontour=clcontour, fsize=fsize)
      ggsave_plotly_panel(sprintf("%s_%d-%d",PROCNAME,c1,c2), g1, g2)
   }
}


repeat {

   pc1 <- KSord[1]
   pc2 <- KSord[2]
   plot_panel(pc1,pc2)
   g1 <- comp.barplot(M,pc1,min(dim(M)[1],20),title=paste("IC",pc1), ggplot=TRUE)
   g2 <- comp.barplot(M,pc2,min(dim(M)[1],20),title=paste("IC",pc2), ggplot=TRUE)

   if (nbc==2) {
      GDD(sprintf("%s_pcvars",PROCNAME), type="svg")
      grid.arrange(g1, g2, nrow = 1)
      GDD.off()
      break
   }

   pc3 <- KSord[3]
   plot_panel(pc1,pc3)
   plot_panel(pc2,pc3)
   g3 <- comp.barplot(M,pc3,min(dim(M)[1],20),title=paste("IC",pc3), ggplot=TRUE)

   if (nbc==3) {
      GDD(sprintf("%s_pcvars",PROCNAME), type="svg")
      grid.arrange(g1, g2, g3, nrow = 1)
      GDD.off() 
      break
   }

   pc4 <- KSord[4]
   plot_panel(pc1,pc4)
   plot_panel(pc2,pc4)
   plot_panel(pc3,pc4)
   g4 <- comp.barplot(M,pc4,min(dim(M)[1],20),title=paste("IC",pc4), ggplot=TRUE)

   GDD(sprintf("%s_pcvars_%d-%d",PROCNAME,pc1,pc2), type="svg")
   grid.arrange(g1, g2,nrow = 1)
   GDD.off() 
   GDD(sprintf("%s_pcvars_%d-%d",PROCNAME,pc3,pc4), type="svg")
   grid.arrange(g3, g4,nrow = 1)
   GDD.off() 
   break
}


