## NetSILGGM.R ##
if (LAUNCH==0) {
   print("NO NetSILGGM");
   quit();
}
#######################################################################################
## NetSILGGM                                                                          ##
#######################################################################################
## Aim: SILGGM (Statistical Inference of Large-scale Gaussian Graphical Model) allows user
##      to analyze a large-scale variable-variable network based on Gaussian graphical model (GGM).
##      It includes four main approaches in statistical inference of high-dimensional GGM, 
##      and provides statistically efficient inference on both individual variable pair and 
##      whole-scale variable pairs.
##
##
## Dependency: SILGGM, igraph, networkD3
## Version 1.0 - Dec 2018 - CC Daniel Jacob
########################################################################################

CHARGE <- 300*(gravity-1)-30
FDR <- 1
PNGLIMIT_EDGES <- 500
IMGTYPE <- "png"
MAXV <- 10
GLOBAL <- FALSE

#-----------------------------------------------
 suppressMessages(library(foreach))
 suppressMessages(library(doParallel))
 suppressMessages(library(SILGGM))
#-----------------------------------------------
set.seed(123)

repet <- dataInMat[,1]
X<-as.matrix(dataInMat[,-1])

if (assoc1==1 && assoc2==1 && dim(association)[1]>1) {
   M <- X
   CLSET <- levels(as.factor(association$CLID))
   for( i in 1:length(CLSET)) {
      CL <- as.character(association$VAR[ association$CLID==CLSET[i]])
      V <- apply( M[ , colnames(M) %in% CL ], 1, mean )
      M <- cbind( V, M[ , !(colnames(M) %in% CL) ] )
      colnames(M)[1] <- CLSET[i]
   }
   X <- M
   assoc1 <- 0
}

aovSel <- function(X,fac) {
   nbvar <- NMAX
   tcorr <- TCORR
   if (PTYPE==0) {
      aov.fac <- function(x) {unlist(summary(aov(x ~ factors[,fac])), use.names=F)[9]; }
   } else {
      Group <- as.factor(factors[,fac])
      aov.fac <- function(x) { as.numeric(unlist(kruskal.test(x ~ Group), use.names=F)[3]); }
   }
   aov.vec<-t(apply(X, 2, aov.fac));
   if(tcorr != "none") aov.vec <- p.adjust(aov.vec, tcorr)
   ord.inx <- order(as.numeric(aov.vec), decreasing = FALSE);
   aov.vec <- as.matrix(aov.vec[ord.inx]);
   nbcol <- min( dim(aov.vec)[1], nbvar )
   rownames(aov.vec) <- colnames(X[,ord.inx])
   metdata <- as.matrix(X[,rownames(aov.vec)[c(1:nbcol)]])
   metdata
}

NetSilGGM <- function (X, grp_level, qval)
{
    savePID()
    lambda <- NULL
    if(lambdamode==1) lambda <- lambdaval
    netData <- NULL
    CCNodes <- NULL

    set.seed(123)
    tryCatch({
       sink(stderr(), type="output")
       out <- SILGGM::SILGGM(X, method = METH, lambda = lambda, global = GLOBAL, alpha = qval, ndelta = NULL, 
                     true_graph = NULL, cytoscape_format = TRUE, csv_save = FALSE, directory = NULL)
       sink()
       CRIT <- sum(out$cytoscape_format_table$p_precision<qval)
       
       if (is.na(CRIT) || CRIT==0) {
           cat("Group level =", grp_level,"\n")
           cat("-- No significant dependence with the chosen p-value. Try to increase p.value and/or rerun without adjusting p.values\n");
       } else {
       
           netData <- out$cytoscape_format_table[out$cytoscape_format_table$p_precision<qval, ]
           colnames(netData) <- c("Variable1","Variable2","precision","Corr","CI_low_precision","CI_high_precision","z_score_precision","p_precision")
       
           # Cross-Connectivity of Nodes
           L <- c(netData$Variable1,netData$Variable2)
           L <- L[order(L, decreasing=F)]
           Nodes <- unique(L)
           L <- simplify2array(lapply( Nodes, function(x) { sum(L==x) }))
           names(L) <- Nodes
           L <- L[1:min(MAXV, length(L) )]
           CCNodes <- data.frame(Level=rep(grp_level, length(L)), Variables=names(L), Connection=as.numeric(L))
       
           cat("Group level ", grp_level,": OK\n")
       }
    } , error = function(err) {
           cat("Group level ", grp_level,": ERROR\n")
    })    
    list( netData=netData, CCNodes=CCNodes )
}

netPlot <- function(netData, facname, grp_level, qval, OUTFILE)
{
   if (dim(netData)[1] < PNGLIMIT_EDGES) {
      link_colors <- netData$Color
      level1 <- paste0("<font color=\"red\">Positive<\\/font>")
      level2 <- paste0("<font color=\"green\">Negative<\\/font>")
      legendGraph <- paste0("SILGGM Network<br>",facname," - ",grp_level,": ", level1," vs ",level2,"<br>Method=",METH,"<br>q-value=",qval)
      net_plot(netData, link_colors=netData$Color, legendGraph=legendGraph, OUTFILE=OUTFILE)
   } else {
      cat("Warning:",grp_level, ": the graph plotting was not done due to the excessive size of links ( >",PNGLIMIT_EDGES,")\n")
   }
}

main_launch<-function(input_data,colfac,qval)
{
    savePID()
    groups <- factors[,colfac]
    grp_levels<- levels(as.factor(groups))
    nbgrp <- length(grp_levels)
    if (varsel==1) input_data <- aovSel(input_data,colfac)
    comb <- function(x, ...) {  mapply(rbind,x,...,SIMPLIFY=FALSE); }
    net <- foreach(i=1:nbgrp, .combine=comb, .multicombine=TRUE) %dopar% {
       sub_groups<-groups[which(groups %in% grp_levels[i])]
       X <- input_data[factors[,colfac] %in% sub_groups,]
       out <- NetSilGGM(X, grp_levels[i], qval)
       OUTFILE <- sprintf("F%d_NET_Graph_%d.html",colfac-1,i);
       if (!is.null(out$netData)) netPlot(out$netData, colnames(factors)[colfac], grp_levels[i], qval, OUTFILE)
       list( netData=out$netData, CCNodes=out$CCNodes)
    }
    if (!is.null(net$netData)) {
       OUTFILE <- sprintf("F%d_NET_Graph_Edges.txt",colfac-1)
       write.table(net$netData, OUTFILE, row.names=F, col.names=T, na="", quote=F, sep="\t")
       handsontable(OUTFILE)
    }
    if (!is.null(net$CCNode)) {    
       OUTFILE <- sprintf("F%d_NET_Connect.txt",colfac-1)
       write.table(net$CCNodes, OUTFILE, row.names=F, col.names=T, na="", quote=F, sep="\t")
       handsontable(OUTFILE)
    }

}

if ( dim(X)[2]<PNGLIMIT_EDGES) {
    registerDoParallel(cores=2)
} else {
    registerDoParallel(cores=NCPU)
}

if (TSET=="alllevels") {

    savePID()
    MAXV <- 25
    if ( (varsel==1) && (length(levels(fac.v2))>1 || length(levels(fac.v1))>1) ) {
       if (is.null(colnames(factors))) TFAC2 <- 1
       X <- aovSel(X,TFAC2+1)
    }
    net <- NetSilGGM(X, "All levels", QVAL)
    if (!is.null(net$netData)) {
       netPlot(net$netData, "", "All levels", QVAL, "NET_Graph.html")
       OUTFILE <- "NET_Graph_Edges.txt"
       write.table(net$netData, OUTFILE, row.names=F, col.names=T, na="", quote=F, sep="\t")
       handsontable(OUTFILE)
       OUTFILE <- "NET_Connect.txt"
       write.table(net$CCNodes, OUTFILE, row.names=F, col.names=T, na="", quote=F, sep="\t")
       handsontable(OUTFILE)
    }

} else {

  # Depending on Factor selection
  if ( length(levels(fac.v2))>1 || length(levels(fac.v1))>1 ) {
     if (is.null(colnames(factors)))
        TFAC=1
     
     if (TFAC==1 || NBFAC==1)
         main_launch(X, colfac=fac1, qval=QVAL)
     
      if (TFAC==2 && NBFAC==2)
         main_launch(X, colfac=fac2, qval=QVAL)
     
     if (TFAC==0 && NBFAC==2) {
         colfac <- c(fac1, fac2)
         pit <- foreach(i=1:2) %dopar% { main_launch(X, colfac=colfac[i], qval=QVAL); }
     }
  
  }

}
