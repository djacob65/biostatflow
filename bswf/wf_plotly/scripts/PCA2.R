## MYACP.R ##
if (LAUNCH==0) {
   print("NOPCA");
   quit();
}
#######################################################################################
## PCA                                                                      ##
#######################################################################################
## Aim: Principal Components Analysis
##
##
## Dependency: 
## Version 1.0 - Oct 2010 - CC Daniel Jacob CBiB
#######################################################################################

X<-na.omit(dataInMat[,-1])

if (assoc0==1 && dim(association)[1]>1) assoc1 <- 1

if (assoc1==1 && dim(association)[1]>1) {
    assoc2 <- 1
    if (assocm) {
        cat('Merge Variables in the same Cluster ...')
        X <- get_Clusters(X, MAGGLO)
        assoc2 <- 0
    }
}
cat("OK\n")

MAXDIM <- min(25, min( dim(X)[1], dim(X)[2] ) )

pc<-prcomp(X,retx=TRUE,scale=FALSE, rank=MAXDIM)
sd <- pc$sdev
eigenvalues <- sd^2
evnorm <- (100*eigenvalues/sum(eigenvalues))[1:min(10,MAXDIM)]

# See http://www.sthda.com/english/wiki/principal-component-analysis-in-r-prcomp-vs-princomp-r-software-and-data-mining
var_cor_func <- function(var.loadings, comp.sdev){var.loadings*comp.sdev}
var.cor <- t(apply(pc$rotation, 1, var_cor_func, pc$sdev)) # correlation
var.cos2 <- var.cor^2 # variable qualities 
  
# variable contributions (in percent)
# var.cos2*100/total Cos2 of the component
comp.cos2 <- apply(var.cos2, 2, sum)
contrib <- function(var.cos2, comp.cos2){var.cos2*100/comp.cos2}
var.contrib <- t(apply(var.cos2,1, contrib, comp.cos2))
  
colnames(var.cor) <- colnames(var.cos2) <- colnames(var.contrib) <- paste0("PC", 1:ncol(var.cor))


PROCNAME="PCA";

OUTFILE <- sprintf("%s_summary.txt",PROCNAME);
sink(OUTFILE)
print ( summary(pc) )
sink()

if (fplot3d==1) {

    plot3D.scores(pc$x, evnorm, fac1, ps=f3dps, PROCNAME)

    if (NBFAC>1) plot3D.scores(pc$x, evnorm, fac2, ps=f3dps, PROCNAME)

    plot3D.loadings(pc$rotation, evnorm, ps=f3dps, PROCNAME)
}

if(TRUE) {
OUTFILE <- sprintf("%s_loadings.txt",PROCNAME);
saveMat(pc$rotation[, c(1:MAXDIM)], OUTFILE)
handsontable(OUTFILE)

OUTFILE <- sprintf("%s_scores.txt",PROCNAME);
rownames(pc$x) <- trim(factors[,1])
saveMat(pc$x[, c(1:MAXDIM)], OUTFILE, firstlabel="Samples")
handsontable(OUTFILE)

OUTFILE <- sprintf("%s_contrib.txt",PROCNAME);
saveMat(var.contrib[, c(1:MAXDIM)], OUTFILE)
handsontable(OUTFILE)

}

par(fig=c(0, 1, 0, 1))
par(ps=2*LS)
par(cex=1)

GDD(sprintf("%s_evnorm",PROCNAME), type="svg")
ggplot.evnorm(evnorm)
GDD.off() 

M <- pc$rotation
g1 <- comp.barplot(M,pc1,min(dim(M)[1],20),title=paste("PC",pc1), ggplot=TRUE)
g2 <- comp.barplot(M,pc2,min(dim(M)[1],20),title=paste("PC",pc2), ggplot=TRUE)
g3 <- comp.barplot(M,pc3,min(dim(M)[1],20),title=paste("PC",pc3), ggplot=TRUE)

GDD(sprintf("%s_pcvars",PROCNAME), type="svg")
grid.arrange(g1, g2, g3, nrow = 1)
GDD.off() 

#LS <- LS/2
par(ps=2*LS)
par(cex=1)
cexlabel=1.2*(LS-1)/5.0+0.8

gWIDTHm <- gWIDTH * 2
gHEIGHTm <- gHEIGHT * 2


plotPCA <- function(pc, c1, c2) {
   if (NBFAC>1) {
      g1 <- ggplot.scores(pc$x,c1,c2, groups=fac.v1, EV=evnorm, main=paste0("Scores - ",colFacteur[fac1]), 
                          gcolfac=2, glabels=glabels, psize=psize, gcontour=gcontour, params=list(cellipse=cellipse) )
      g2 <- ggplot.scores(pc$x,c1,c2, groups=fac.v2, EV=evnorm, main=paste0("Scores - ",colFacteur[fac2]),
                          gcolfac=3, glabels=glabels, psize=psize, gcontour=gcontour, params=list(cellipse=cellipse) )
      ggsave_plotly_panel(sprintf("%s-scores_%d-%d",PROCNAME,c1,c2), g1, g2)

      g3 <- ggplot.loadings(pc$rotation,c1,c2, EV=evnorm, main="Loadings", gcontour=clcontour, fsize=fsize)
      ggsave_plotly(sprintf("%s-loadings_%d-%d.html",PROCNAME,c1,c2), g3)
   } else {
      g1 <- ggplot.scores(pc$x,c1,c2, groups=fac.v1, EV=evnorm, main=paste0("Scores - ",colFacteur[fac1]), 
                          gcolfac=2, glabels=glabels, psize=psize, gcontour=gcontour, params=list(cellipse=cellipse) )
      g2 <- ggplot.loadings(pc$rotation,c1,c2, EV=evnorm, main="Loadings", gcontour=clcontour, fsize=fsize)
      ggsave_plotly_panel(sprintf("%s_%d-%d",PROCNAME,c1,c2), g1, g2)
   }
}

plotPCA(pc,pc1,pc2);
plotPCA(pc,pc1,pc3);
plotPCA(pc,pc2,pc3);

