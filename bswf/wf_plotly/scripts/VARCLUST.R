##################################################
## R scripts for BioStatFlow
##
## Author: Daniel Jacob, daniel.jacob <at> inra.fr
## UMR 1332 BFP, INRA Villenave d'Ornon
##
## License: GNU GPL (>= 2)
###################################################

## VARCLUST.R ##
if (LAUNCH==0) {
   print("NO Clustering");
   quit();
}

suppressMessages(library(foreach))
suppressMessages(library(doParallel))
suppressMessages(library(amap))

PARSIZE <- 1000
PARSIZE2 <- 150

gWIDTH <- 800
gHEIGHT <- 600

#MINCSIZE <- 2
#MAXCSIZE <- 40

distmeth <- 'euclidean'
hcmeth <- 'complete'

stats_comp <- TRUE

YLAB<-colnames(dataInMat)[1]

nrows<-dim(matrix)[1]
ncols<-dim(matrix)[2]

x<-as.matrix(matrix)

assofile <- sprintf("../association.%s",SEPEXT)

opar <- par()
par(fig=c(0, 1, 0, 1))
par(ps=2*LS)
par(cex=1)

if (TYPECLUST=='hca') {
  distmeth <- DMETH
  hcmeth <- HCMETH
  vcutusr <- ifelse(vcuttree==0, 0, vcutval)
  outclust <- get_Clusters_hca(x, vcutusr=vcutusr, distmeth=distmeth, hcmeth=hcmeth, vcutmin=vcutmin, maxcsize=MAXCSIZE, mincsize=MINCSIZE)
}

if (TYPECLUST=='corr') {
  cval <- ifelse(CORR==0, 0, corrval)
  if ( dim(matrix)[2] > PARSIZE && stats_comp) registerDoParallel(cores=NCPU)
  outclust <- get_Clusters_corr(x, cval=cval, dC=dcval, maxcsize=MAXCSIZE, mincsize=MINCSIZE, stats_comp=stats_comp, ncpu=NCPU )
}

# Get the association table: Variables <=> CLusterID
association <- outclust$clustertab[,c(1,2)]
colnames(association) <- c("VAR","CLID")

# Get the unique cluster list
CLUST <- unique(association[,2])
CLUST <- CLUST[order(CLUST)]

# Output as Associations
if (file.exists(assofile)){
   unlink(assofile)
}
if (sassoc>0) {
   write.table(association,assofile,row.names=F,sep=SEPCHAR,dec='.')
}

OUTFILE <- "clusters_Crit.txt"
write.table(outclust$vstats, OUTFILE, quote=F, sep="\t", row.names=FALSE, col.names=TRUE)
handsontable(OUTFILE)

OUTFILE <- "clusters_list.txt"
if (numvar>0) {
   clmat <- cbind (association, gsub("^X", "", gsub(BUCCHAR, "", gsub("_", ".", association[,1]))) )
   colnames(clmat) <- c("VAR","CLID","PPM")
} else {
   clmat <- association
}
write.table(clmat, OUTFILE, quote=F, sep="\t", row.names=FALSE, col.names=TRUE)
handsontable(OUTFILE)

OUTFILE <- "clusters_mat.txt";
sink(OUTFILE)
MedCorr <- NULL
VarCnt <- NULL
for (cl in 1:length(CLUST)) {
   VARS <- association[association[,2] == CLUST[cl],1]
   M <- matrix[ , VARS ]
   VarCnt <- c(VarCnt, length(VARS))

   CMETH<-'pearson'
   cor_mat <- cor(M,method=CMETH)
   cor_mat[ lower.tri(cor_mat, diag=TRUE) ]<- 0
   vcorr <- cor_mat[ cor_mat!=0 ]
   MedCorr <- c(MedCorr, median(vcorr))
   cat(sprintf("Cluster %s: Range Corr = [%5.3f,%5.3f] - Median = %5.3f\n",CLUST[cl],min(vcorr),max(vcorr), median(vcorr)))
   cat("-------------------------------------------------------\n")
   print(format(cor_mat,digit=3,zero.print=".",drop0trailing=T,width=10),quote=F)
   cat("\n\n")
}
sink()

cat("OK\n")

GDD(file = "Corr_Distributions", type = "svg")
  layout(matrix(1:2, 1, 2,byrow = TRUE))
  par(mar=c(5, 8, 4, 2) + 0.1)
  h <- hist(MedCorr, main="Distribution of median correlations", xlab="correlation", cex.main=2, cex.lab=2, cex.axis=2, col="lightsteelblue")
  xfit <- seq(min(MedCorr), max(MedCorr), length = 40) 
  yfit <- dnorm(xfit, mean = mean(MedCorr), sd = sd(MedCorr)) 
  yfit <- yfit * diff(h$mids[1:2]) * length(MedCorr) 
  lines(xfit, yfit, col = "darkblue", lwd = 2)
  h <- hist(VarCnt, breaks=20, main="Clusters size distribution", xlab="size", cex.main=2, cex.lab=2, cex.axis=2, col="lightsteelblue")
  multiplier <- h$counts / h$density
  mydensity <- density(VarCnt)
  mydensity$y <- mydensity$y * multiplier[1]
  lines(mydensity, col = "darkred", lwd = 1, lty=2)
GDD.off()

# Interactive image - Vstats plots
if (stats_comp) {
  ggsave_plotly("Stats_Clustering.html", plot.Criterion(outclust))
}

# PNG/SVG image - Boxplot of Clusters
#---- BOXPLOT -----
if (length(CLUST) < PARSIZE2) {
   # Get Data before Normalization
   cat('Get Data before Normalization\n')
   if (USE_DT==1) {
      dataInMat<- fread(paste0(dirname(getwd()),'/p4/data4.',SEPEXT), dec=".",sep=SEPCHAR, verbose=F, showProgress=F, data.table=F)
   } else {
      dataInMat <- read.delim(paste0(dirname(getwd()),'/p4/data4.',SEPEXT), as.is=TRUE, dec='.', sep=SEPCHAR, comment.char="#")
   }
   X<-as.matrix(dataInMat[,-1])
   X[X<=0]<-0.0001*max(X)
   ggsave_plotly("boxclusters.html", plot.Clusters(X,outclust))
}

assoc1 <- 1  ## Use Associations
assoc2 <- 1  ## Associated Labels
assoc3 <- 0  ## Highlight Lables


fac_svg <- factors

#---- MDS PLOTS -----
if ( dim(matrix)[2] < PARSIZE ) {

   MSDLabels <- "MDS"
   dist.r <- Dist(x, method = distmeth, nbproc = NCPU)
   dist.c <- Dist(t(x), method = distmeth, nbproc = NCPU)
   fit.r <- cmdscale(dist.r,eig=TRUE, k=2) # k is the number of dim
   fit.c <- cmdscale(dist.c,eig=TRUE, k=2) # k is the number of dim
   
   # Explained variances
   evnorm <- simplify2array(lapply(1:2, function(i) { 100*sum(cor(fit.r$points[,i],X)^2)/dim(X)[2] } ))
   names(evnorm) <- lapply(c(1:2), function(x) paste("PC",x))

   if (TYPECLUST=='hca') {
      gLabel.c <- sprintf("%s - Variables; cutree = %f",MSDLabels,outclust$vcrit);
   } else {
      gLabel.c <- sprintf("%s - Variables; corr = %f +/- %f",MSDLabels,outclust$vcrit, outclust$params$dC);
   }
   g1 <- ggplot.loadings(fit.c$points,1,2, main=gLabel.c, gcontour=clcontour)
   if (clcontour=="encircle") {
       ggsave(file=sprintf("%s_Variables.svg",MSDLabels), plot=g1, device="svg", width=10, height=8)
   } else {
       ggsave_plotly(sprintf("%s_Variables.html",MSDLabels), g1)
   }

   if (NBFAC>1) {
      g2 <- ggplot.scores(fit.r$points,1,2, groups=fac.v1, EV=evnorm, main=paste0("MDS Scores - ",colFacteur[fac1]), 
                          gcolfac=2, glabels=FALSE, psize=2, gcontour="ellipse", params=list(cellipse=0.95) )
      g3 <- ggplot.scores(fit.r$points,1,2, groups=fac.v2, EV=evnorm, main=paste0("MDS Scores - ",colFacteur[fac2]),
                          gcolfac=3, glabels=FALSE, psize=2, gcontour="ellipse", params=list(cellipse=0.95) )
      ggsave_plotly_panel(sprintf("%s_Samples",MSDLabels), g2, g3)

   } else {
      g2 <- ggplot.scores(fit.r$points,1,2, groups=fac.v1, EV=evnorm, main=paste0("MDS Scores - ",colFacteur[fac1]), 
                          gcolfac=2, glabels=FALSE, psize=2, gcontour="ellipse", params=list(cellipse=0.95) )
      ggsave_plotly(sprintf("%s_Samples.html",MSDLabels), g2)
   }
}

#---- HCA PLOTS -----
if ( TYPECLUST=='hca' && dim(matrix)[2] < PARSIZE ) {

   
   suppressMessages(library(dendextend))
   
   opar <- par()
   factors <- fac_svg 
   
   # Variables Dendrogram 
   hc.c <- hclust(dist.c,method=hcmeth)
   hcrit <- outclust$vcrit*( max(hc.c$height) + min(hc.c$height) )

   cH.c <- 1
   pt.c <- max(0.5, min(1-(ncols-25)/500,1))
   OUTIMG <- "HCA_Variables";
   GDD(file = OUTIMG, type = IMGTYPE, width = gWIDTH, height = gHEIGHT*cH.c, pointsize=20)
   par(mar=c(4,1,1,8))
   
   dend_02 <- hc.c %>% as.dendrogram

   cols <- rep( 'black', length(dend_02 %>% labels))
   CLUST <- unique(association[,2])
   colors <- rainbow(length(CLUST), s=0.85, v=0.7)
   for (cl in 1:length(CLUST)) {
      VARS <- association[association[,2] == CLUST[cl],1]
      cols[ dend_02 %>% labels %in% VARS ] <- colors[cl+1]
   }

   L <- labels(dend_02)
   labels(dend_02) <- sapply( 1:length(L), function(x) {
            if(L[x] %in% association[,1]){ paste0(L[x]," (",association[which(L[x] == association[,1]),2],")") } else { L[x] }
   })
   
   nbranch <- min(length(CLUST), 10)
   dend_02 %>% set("branches_k_color", k = nbranch) %>% set("labels_colors", cols) %>% set("labels_cex", 0.5*pt.c)  %>% plot(horiz = TRUE)
   abline(v=hcrit,col="red");
   GDD.off()
   
   par <- opar

}
