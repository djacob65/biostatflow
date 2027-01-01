if (LAUNCH==0) {
   print("NO MDS");
   quit();
}
#######################################################################################
## MDS
#######################################################################################
## Aim: MultiDimensional Scaling
##
## - LAUNCH: boolean (if LAUNCH=0 the treatment is not done)
##
## Version 1.0 - Oct 2010 - CC Daniel Jacob CBiB
#######################################################################################

suppressMessages(library(foreach))
suppressMessages(library(doParallel))
suppressMessages(library(amap))
suppressMessages(library(MASS))

matrix<-na.omit(matrix)
X<-as.matrix(matrix)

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

MAXDIM <- min(10, min( dim(X)[1], dim(X)[2]-1 ) )

distmeth <- DMETH

if (!exists("NBC")) NBC <- 2
if (abs(NBC)>10) nbc <- 10 else nbc <- abs(NBC) 


# Row Classification
cat('Row Classification ...')
dist.r <- Dist(X, method = distmeth, nbproc = NCPU)
cat("OK\n")

# Column Classification
cat('Column Classification ...')
dist.c <- Dist(t(X), method = distmeth, nbproc = NCPU)
cat("OK\n")

cat('MDS Rows  ...')
if (ALGO=="metric") {
   fit.r <- cmdscale(dist.r, eig=FALSE, k=NBC, add=TRUE) # k is the number of dim
} else {
   fit.r <- isoMDS(dist.r, k=NBC) # k is the number of dim
}
S <- fit.r$points
cat("OK\n")

cat('MDS Columns  ...')
if (ALGO=="metric") {
   fit.c <- cmdscale(dist.c, eig=FALSE, k=NBC, add=TRUE) # k is the number of dim
} else {
   fit.c <- isoMDS(dist.c, k=NBC) # k is the number of dim
}
M <- fit.c$points
cat("OK\n")

PROCNAME <- "MDS";

if(TRUE) {
colnames(S) <- strsplit(paste('PC', c(1:NBC), sep="", collapse=" "), " ")[[1]]
colnames(M) <- strsplit(paste('PC', c(1:NBC), sep="", collapse=" "), " ")[[1]]

OUTFILE <- sprintf("%s_loadings.txt",PROCNAME);
saveMat(M, OUTFILE, firstlabel="Variable")
handsontable(OUTFILE)

OUTFILE <- sprintf("%s_scores.txt",PROCNAME);
saveMat(S, OUTFILE, firstlabel="Samples")
handsontable(OUTFILE)

}

# Explained variances
evnorm <- simplify2array(lapply(1:NBC, function(i) { 100*sum(cor(S[,i],X)^2)/dim(X)[2] } ))
names(evnorm) <- lapply(c(1:NBC), function(x) paste("PC",x))

GDD(sprintf("%s_evnorm",PROCNAME), type="svg")
ggplot.evnorm(evnorm)
GDD.off() 

if (fplot3d==1 && NBC>2) {

    plot3D.scores(S, evnorm, fac1, ps=f3dps, PROCNAME)

    if (NBFAC>1) plot3D.scores(S, evnorm, fac2, ps=f3dps, PROCNAME)

    plot3D.loadings(M, evnorm, ps=f3dps, PROCNAME)
}

plot_panel <- function(c1, c2) {
   if (NBFAC>1) {
      OUTIMG <- sprintf("%s-scores_%d-%d",PROCNAME,c1,c2)
      g1 <- ggplot.scores(S,c1,c2, groups=fac.v1, EV=evnorm, main=paste0("MDS Scores - ",colFacteur[fac1]), 
                          gcolfac=2, glabels=glabels, psize=psize, gcontour=gcontour, params=list(cellipse=cellipse) )
      g2 <- ggplot.scores(S,c1,c2, groups=fac.v2, EV=evnorm, main=paste0("MDS Scores - ",colFacteur[fac2]),
                          gcolfac=3, glabels=glabels, psize=psize, gcontour=gcontour, params=list(cellipse=cellipse) )
      ggsave_plotly_panel(OUTIMG, g1, g2)
      #GDD(OUTIMG, type="svg"); grid.arrange(g1, g2, nrow = 1); GDD.off() 

      OUTIMG <- sprintf("%s-loadings_%d-%d",PROCNAME,c1,c2)
      g3 <- ggplot.loadings(M,c1,c2, EV=evnorm, main="Loadings", gcontour=clcontour, fsize=fsize)
      ggsave_plotly(paste0(OUTIMG,'.html'), g3)
      #GDD(OUTIMG, type="svg"); grid.arrange(g3, nrow = 1); GDD.off() 

   } else {
      g1 <- ggplot.scores(S,c1,c2, groups=fac.v1, EV=evnorm, main=paste0("Scores - ",colFacteur[fac1]), 
                          gcolfac=2, glabels=glabels, psize=psize, gcontour=gcontour, params=list(cellipse=cellipse) )
      g2 <- ggplot.loadings(M,c1,c2, EV=evnorm, main="Loadings", gcontour=clcontour, fsize=fsize)
      ggsave_plotly_panel(sprintf("%s_%d-%d",PROCNAME,c1,c2), g1, g2)
   }
}

repeat {

   plot_panel(pc1,pc2)
   g1 <- comp.barplot(M,pc1,min(dim(M)[1],20),title=paste("IC",pc1), ggplot=TRUE)
   g2 <- comp.barplot(M,pc2,min(dim(M)[1],20),title=paste("IC",pc2), ggplot=TRUE)

   if (nbc==2) {
      GDD(sprintf("%s_pcvars",PROCNAME), type="svg")
      grid.arrange(g1, g2, nrow = 1)
      GDD.off()
      break
   }

   plot_panel(pc1,pc3)
   plot_panel(pc2,pc3)
   g3 <- comp.barplot(M,pc3,min(dim(M)[1],20),title=paste("IC",pc3), ggplot=TRUE)

   if (nbc==3) {
      GDD(sprintf("%s_pcvars",PROCNAME), type="svg")
      grid.arrange(g1, g2, g3, nrow = 1)
      GDD.off() 
      break
   }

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

