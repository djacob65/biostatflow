## MYHCA.R ##
if (LAUNCH==0) {
   print("NO HCA");
   quit();
}
#######################################################################################
## HCA                                                                               ##
########################################################################################
## Aim: Hierarchical Cluster Analysis
##
##
## Dependency: hyperSpec, version 0.98-20161118
##
## Version 1.0 - Oct 2010 - CC Daniel Jacob CBiB
## Version 1.2 - June 2017 - CC Daniel Jacob INRA
########################################################################################

suppressMessages(library(hyperSpec))

gWIDTH <- 800
gHEIGHT <- 600

opar <- par()
par(fig=c(0, 1, 0, 1))
par(ps=6)
par(cex=1)

MaxVar <- 50
distmeth <- DMETH
hcmeth <- HCMETH

MIN_CSIZE <- 2

matrix <- as.matrix(dataInMat[,-1])
rownames(matrix) <- dataInMat[,1]

if (assoc0==1 && dim(association)[1]>1) assoc1 <- 1

if (assoc1==1 && dim(association)[1]>1) {
    if (assocm) {
        cat('Merge Variables in the same Cluster ...')
        matrix <- get_Clusters(matrix, MAGGLO)
    }
}
cat("OK\n")

if (varsel==1) {
   if (TFAC==1 || NBFAC==1) { fac <- fac1; } else { fac <- fac2; }
   nbvar <- NMAX
   tcorr <- TCORR
   if (PTYPE==0) {
      aov.fac <- function(x) {unlist(summary(aov(x ~ factors[,fac])), use.names=F)[9]; }
   } else {
      Group <- as.factor(factors[,fac])
      aov.fac <- function(x) { as.numeric(unlist(kruskal.test(x ~ Group), use.names=F)[3]); }
   }
   aov.vec<-t(apply(as.matrix(matrix), 2, aov.fac));
   if(tcorr != "none") aov.vec <- p.adjust(aov.vec, tcorr)
   ord.inx <- order(as.numeric(aov.vec), decreasing = FALSE);
   aov.vec <- as.matrix(aov.vec[ord.inx]);
   nbcol <- min( dim(aov.vec)[1], nbvar )
   rownames(aov.vec) <- colnames(matrix[,ord.inx])
   metdata <- as.matrix(matrix[,rownames(aov.vec)[c(1:nbcol)]])
   matrix <- metdata
}

nrows<-dim(matrix)[1]
ncols<-dim(matrix)[2]

x<-as.matrix(matrix)

if (distmeth=='pearson') {
   dist.r <- pearson.dist(x)
   dist.c <- pearson.dist(t(x))
} else {
   dist.r <- dist(x,method=distmeth)
   dist.c <- dist(t(x),method=distmeth)
}

# Row Classification
hc.r <- hclust(dist.r,method=hcmeth)

# Column Classification
hc.c <- hclust(dist.c,method=hcmeth)

#---- HCA PLOTS -----

library(dendextend)

opar <- par()

# Samples Dendrogram 

cH.r <- min(max(1,nrows/50),2)
OUTIMG <- "HCA_Samples";
GDD(file = OUTIMG, type = IMGTYPE, width = gWIDTH, height = gHEIGHT*cH.r, pointsize=20)

par(mar=c(4,1,1,8))
if (NBFAC>1) par(mar=c(4,1,1,20))

if (varsel==1) {
   if (TFAC==1 || NBFAC==1) { fac <- fac1; } else { fac <- fac2; }
} else {
  fac <- fac1
}

dend_01 <- hc.r %>% as.dendrogram
dfac <- fac
F1cols <- rep( 'darkblue', length(dend_01 %>% labels))
f1colors=fac.colors[[dfac]]
for( i in 1:length(unique(sort(factors[,dfac])))) {
   F1cols[ labels(dend_01) %in% as.character( factors[factors[,dfac]==unique(sort(factors[,dfac]))[i],1] ) ] <- f1colors[i]
}

colBars <- F1cols
LabelBars <- colFacteur[dfac]

if (NBFAC>1) {
   dfac <- ifelse( fac==fac1, fac2, fac1 )
   F2cols <- rep( 'darkblue', length(dend_01 %>% labels))
   f2colors=fac.colors[[dfac]]
   for( i in 1:length(unique(sort(factors[,dfac])))) {
      F2cols[ labels(dend_01) %in% as.character( factors[factors[,dfac]==unique(sort(factors[,dfac]))[i],1] ) ] <- f2colors[i]
   }
   colBars <- cbind( F2cols, colBars  )
   LabelBars <- c( colFacteur[dfac], LabelBars )
}

dend_01 <- dend_01 %>% branches_attr_by_clusters(as.numeric(as.factor(labels(dend_01))), values = colBars )
dend_01 %>% set("branches_lwd", 2)%>% set("labels_colors", F1cols) %>% set("labels_cex", 0.5) %>% plot(horiz = TRUE)
colored_bars(colors = colBars, dend = dend_01, rowLabels=LabelBars, horiz = TRUE, add=TRUE, sort_by_labels_order = FALSE)

GDD.off()

# Variables Dendrogram 

cH.c <- min(max(1,ncols/50),2)
OUTIMG <- "HCA_Variables";
GDD(file = OUTIMG, type = IMGTYPE, width = gWIDTH, height = gHEIGHT*cH.c, pointsize=20)
par(mar=c(4,1,1,8))
dend_02 <- hc.c %>% as.dendrogram
cols <- rep( 'darkblue', length(dend_02 %>% labels))

if (assoc1==1 && assocm==0) {
   Clusters <- sapply( (dend_02 %>% labels), function(x) { ifelse( sum(which( association[,1] %in% x ))>0, association[ which( association[,1] %in% x ), 2 ], 'C0') })
   IdClust <- as.numeric(as.factor(Clusters))
   if (sum(which(Clusters=='C0'))>0) {
      nclust <- length(unique(IdClust))-1
      colClust=c('black', rainbow(nclust, s=0.8, v=0.75))[IdClust]
   } else {
      nclust <- length(unique(IdClust))
      colClust=c(rainbow(nclust, s=0.8, v=0.75))[IdClust]
   }
   dend_02 <- dend_02 %>% branches_attr_by_clusters(IdClust, values = colClust )

} else {
   dend_02 <- dend_02 %>% set("branches_k_color", k = min(10, dim(x)[2])) 
}
dend_02 %>% set("branches_lwd", 2) %>% set("labels_colors", cols) %>% set("labels_cex", 0.5)  %>% plot(horiz = TRUE)
GDD.off()

par <- opar


# HeatMap

suppressMessages(require(graphics))
suppressMessages(require(grDevices))
tryCatch(
    suppressMessages(library(gplots)), 
    error=function(err) {
        # if this produces an error:
        install.packages("gplots",repos="http://cran.cict.fr/")
        library(gplots)
    }
)

FACcols <- rep( 'darkblue', length(rownames(x)))
facolors <- fac.colors[[fac]]
for( i in 1:length(unique(sort(factors[,fac])))) {
   FACcols[ rownames(x) %in% as.character( factors[factors[,fac]==unique(sort(factors[,fac]))[i],1] ) ] <- facolors[i]
}


# Depend if Reverse
if(REVC==1) {
   MX <- t(x)
   Rowv <- dend_02 %>% set("branches_lwd", 3)
   Colv <- dend_01 %>% set("branches_lwd", 3)
} else {
   MX <- x
   Rowv <- dend_01 %>% set("branches_lwd", 3)
   Colv <- dend_02 %>% set("branches_lwd", 3)
}


# If number of points is greater than MaxVar, scale character/Height size
if (IMGTYPE=='png') {
   cexrow <- 0.55
   cexcol <- 0.55
} else {
   cexrow <- 0.85
   cexcol <- 0.85
}
if (varsel) {
   cexrow <- ifelse(REVC==1, 1, 1)
   cexcol <- ifelse(REVC==1, 1, 1)
}

if (nrow(MX)>MaxVar) gHEIGHT <- 1.5*gHEIGHT*(nrow(MX)/MaxVar)
if (gHEIGHT>2500) gHEIGHT <- 2500

OUTIMG <- "HCA_HeatMap";
GDD(file = OUTIMG, type = IMGTYPE, width = gWIDTH, height = gHEIGHT, pointsize=17)
 
par(mar=c(20,1,1,20))

cellcolors <-  list( bluered(64), redgreen(75) )[[CELLCOL]]

# See # https://www.rdocumentation.org/packages/gplots/versions/3.0.1/topics/heatmap.2
if(REVC==1) {
   heatmap.2(MX, distfun=distmeth, hclustfun=hcmeth, Rowv=Rowv, Colv=Colv, col=cellcolors, scale="none", 
         cexCol=cexcol, cexRow=cexrow, density.info="histogram", trace="none", key=TRUE, keysize = 1, key.title=NA,
         ColSideColors=FACcols, reorderfun=function(d, w) reorder(d, w, agglo.FUN = mean) )
} else {
   heatmap.2(MX, distfun=distmeth, hclustfun=hcmeth, Rowv=Rowv, Colv=Colv, col=cellcolors, scale="none", 
         cexCol=cexcol, cexRow=cexrow, density.info="histogram", trace="none", key=TRUE, keysize = 1, key.title=NA,
         RowSideColors=FACcols, reorderfun=function(d, w) reorder(d, w, agglo.FUN = mean) )
}

GDD.off()

